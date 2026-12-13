# Domain model

Terms are defined in the glossary, [CONTEXT.md](../CONTEXT.md). This document
describes the entities as implemented, their invariants, and where each rule
is enforced.

## Entities

```
DeliveryBatch 1 ──< Parcel >── 0..1 Building
                                   (building_id nullable)
ScanLog      (independent audit rows; tracking number only)
AppSettings  (key/value; active_batch_id)
```

### Parcel (`features/parcels/domain/parcel.dart`)

One physical package.

| Field | Meaning |
| --- | --- |
| `id` | UUID v4 |
| `trackingNumber` | Value read from the barcode or typed by the courier. Nullable. Unique, case-insensitive, across all batches when present |
| `barcodeFormat` | Decoder format name (`code128`, …); null for manual entry |
| `recipientName`, `street`, `buildingNumber`, `postalCode`, `city` | Required. Display form, as confirmed by the courier |
| `floor` | Canonical floor (below); null = *Piso desconhecido* |
| `apartment` | Door on the floor: `ESQ`, `DTO`, `FRENTE`, `TRAS`, a literal id (`A`, `3B`), or both when the courier typed one and the floor text held another (`B ESQ`) |
| `entrance` | E.g. `Entrada A`, `Bloco B` |
| `neighbourhood` | Bairro (`Bairro Alto`), optional. Read from a `Bairro …` / `Bº …` line of the label or typed. Groups nearby streets (see GROUPING_RULES §0) |
| `status` | `ParcelStatus` (below) |
| `scannedAt` | Time the parcel was saved |
| `requiresReview` | The data was ambiguous or uncertain. The parcel stays visibly flagged |
| `batchId` | Owning batch |
| `buildingId` | Matched building, or null when the address is too incomplete to match safely |

`ParcelDraft` holds the editable subset that the courier confirms. Nothing is
persisted before the courier confirms. `ScanDraft` (scanning output: tracking
number, barcode format, optional `ExtractedParcelData`) is turned into a
`ParcelDraft` by `ParcelConfirmationCubit`.

### Building (`features/buildings/domain/building.dart`)

A delivery location. It holds the display address of the parcel that created
it, plus a unique `normalizedKey`.

### DeliveryBatch (`features/deliveries/domain/delivery_batch.dart`)

A daily delivery session: `name`, `deliveryDate` (calendar day), `createdAt`.

### ScanLog (`features/scanning/domain/scan_log.dart`)

One audit row per scan outcome: `trackingNumber` (nullable), `scannedAt`,
`scanStatus` (`success`, `duplicate`, `barcodeFailed`, `ocrFailed`,
`cancelled`), and `errorMessage` (a fixed code). It holds no recipient or
address data. Logs are deleted after 30 days.

## Invariants and where they are enforced

| Invariant | Enforced by |
| --- | --- |
| Nothing is saved until the courier confirms the form | `ScannerCubit` persists only scan logs; `ParcelConfirmationCubit.save` is the only create path |
| A tracking number belongs to at most one parcel, case-insensitive, in any batch | `ParcelRepositoryImpl._rejectDuplicate` inside the write transaction (authority); `UNIQUE COLLATE NOCASE` column as backstop, translated to `DuplicateTrackingNumberException` by `guardDb` |
| A blank tracking number is stored as NULL ("no barcode") | `ParcelRepositoryImpl._cleanTracking` |
| Required fields: recipient, street, door number, postal code, city; postal code must be valid `NNNN-NNN` | `ParcelValidator` (blocking errors); the form cannot save while invalid |
| Missing tracking number or floor is allowed but warned | `ParcelValidator` warnings (non-blocking) |
| Floor is stored in canonical form | `FloorExtractor` for OCR; `ParcelConfirmationCubit` canonicalises the courier-typed floor on save with `FloorExtractor.canonicalise` |
| A parcel is saved into the active batch | `ParcelConfirmationCubit.save` reads `watchActive().first`; `NoActiveBatchException` when none |
| Parcel + building resolution are atomic | `ParcelRepositoryImpl.create` / `updateDetails` run in one transaction |
| Status changes follow the transition table | `ParcelRepositoryImpl.updateStatus` (`InvalidStatusChangeException`); the details screen offers only allowed targets |
| Exactly one active batch whenever any batch exists | `DeliveryBatchRepositoryImpl` (below) |
| Deleting a batch deletes its parcels and any building no longer referenced | FK `ON DELETE CASCADE` + cleanup query in `DeliveryBatchRepositoryImpl.delete` |

## Parcel status

`ParcelStatus { pending, outForDelivery, delivered, failed, returned }`. New
parcels start as `pending`.

Allowed transitions (`parcels/domain/parcel_status_rules.dart`):

| From | Allowed targets |
| --- | --- |
| pending | outForDelivery, delivered, failed, returned |
| outForDelivery | delivered, failed, returned |
| delivered | pending |
| failed | pending, outForDelivery, returned |
| returned | pending |

- Going back to `pending` from `delivered`, `failed` or `returned` exists to
  undo a mistake. The details screen asks for confirmation ("Voltar a
  pendente?").
- Marking a parcel `returned` also asks for confirmation ("Marcar como
  devolvida?").
- The repository enforces the table. A disallowed change throws
  `InvalidStatusChangeException`. Setting the status a parcel already has is
  a no-op, not an error. An unknown parcel id throws `NotFoundException`.

## Floor representation (`parcels/domain/floor.dart`)

Canonical values are uppercase with no diacritics:

| Canonical | Meaning | Label (`floorLabel`) | Sort rank (`floorRank`) |
| --- | --- | --- | --- |
| `CAVE2`, `CAVE3`, … | lower basement levels | `2.ª Cave`, … | −12, −13, … (deeper first) |
| `CAVE` | basement | `Cave` | −10 |
| `RC` | rés-do-chão | `R/C` | 0 |
| `LOJA` | shop level | `Loja` | 1 |
| `SOBRELOJA` | mezzanine | `Sobreloja` | 2 |
| `1`, `2`, … | numbered floors | `1.º Andar`, … | n × 10 |
| other text | unrecognised, kept normalised (uppercase, no diacritics) | the text itself | after all recognised floors |
| null | unknown | `Piso desconhecido` | last |

Apartments are free text and are displayed as stored. Parcels on the same
floor with different apartments belong to the same floor group.

## Building identity

`BuildingMatcher.keyFor` (`buildings/domain/building_matcher.dart`) builds a
deterministic key from normalised parts:

```
STREET | NUMBER | NNNN-NNN | CITY [| ENTRANCE]
```

- `street`: `AddressNormalizer.street`. Uppercase, no diacritics, punctuation
  removed. A trailing door number is stripped. The leading street-type
  abbreviation is expanded (`R` → `RUA`, `AV` → `AVENIDA`, `TV` → `TRAVESSA`,
  `LG` → `LARGO`, `PC`/`PCA`/`PR` → `PRACA`, `EST` → `ESTRADA`, `AL` →
  `ALAMEDA`, `BC` → `BECO`, `CALC`/`CC` → `CALCADA`, `URB` → `URBANIZACAO`,
  `QTA` → `QUINTA`, `ROT` → `ROTUNDA`, …). Particles `D`, `DA`, `DE`, `DO`,
  `DAS`, `DOS` are dropped. As a result, "Rua da Sofia" and "R. Sofia" match.
- `number`: `100 A` → `100A`. A range `12-14` is kept. An `n.º` prefix is
  removed. No digit (e.g. `s/n`) → no key.
- `postal code`: must be a valid Portuguese CP4-CP3 (first digit 1–9).
  Otherwise there is no key.
- `city`: normalised text.
- `entrance`: appended only when present.

When any required part is missing or invalid, the key is **null**. The parcel
then gets no building and is never merged with another parcel automatically.

Resolution happens in the repository on create and on every details update.
It looks up the building by key and creates it when absent.

**Manual reassignment.** From the parcel details screen, the courier can move
a parcel to any existing building, or detach it with "Nenhum (separar)".
Grouping trusts `buildingId` as stored, so a manual reassignment determines
the group. Note: editing the parcel's details later (`updateDetails`)
re-resolves the building from the address and replaces a manual
reassignment.

Known simplification: dropping particles assumes that "Rua da X" and "Rua X"
never both exist in the same postal code (marked `ponytail:` in
`address_normalizer.dart`).

## Active batch

The active batch id is stored in `app_settings` under `active_batch_id`.
`DeliveryBatchRepositoryImpl` maintains these rules:

- Creating the first batch (or any batch while none is active) makes it active.
  The batch screen's create action also makes the new batch active.
- `setActive` fails with `NotFoundException` for an unknown id.
- Deleting the active batch promotes the newest remaining batch (by
  `created_at`, then insertion order). Deleting the last batch clears the
  setting.
- A stored id that points at a missing batch never counts as active.

So when at least one batch exists, exactly one batch is active.
