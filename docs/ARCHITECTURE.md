# Architecture

## Overview

The app is a single Flutter client with no backend. The code is organised by
feature. Each feature has up to three layers:

| Layer | Contents | Depends on |
| --- | --- | --- |
| `domain/` | Entities, pure-Dart rules, **ports** (abstract interfaces) | Nothing Flutter-specific (except `equatable`) |
| `data/` | **Adapters** that implement the ports: drift repositories, camera, ML Kit | domain, `core/` |
| `presentation/` | One Cubit per screen, its state, the screen widget | domain ports |

Screens and cubits depend on domain ports such as `ParcelRepository` and
`BarcodeCamera`, never on drift or a plugin directly. This keeps the cubits
testable with mocks and no device.

```
lib/
  main.dart
  app/
    app.dart        MaterialApp: Material 3, locale pt_PT, GlobalMaterialLocalizations
    di.dart         get_it registrations (configureDependencies)
    router.dart     Routes (named routes) + onGenerateRoute
  core/
    database/       AppDatabase (drift), tables, db_guard (error translation)
    errors/         AppException hierarchy (user-facing pt-PT messages)
    utils/          AddressNormalizer
    widgets/        date formatting, status chip
  features/
    scanning/       barcode + label camera, OCR, extraction, scan logs
    parcels/        Parcel, ParcelDraft, ParcelValidator, status rules, floor helpers
    buildings/      Building, BuildingMatcher, BuildingRepository
    deliveries/     DeliveryBatch, DeliveryGroupingService, dashboard/groups/batches
    settings/       privacy information screen
```

## Features

| Feature | Domain (pure Dart) | Data adapters | Presentation |
| --- | --- | --- | --- |
| scanning | `BarcodeCamera`, `LabelCamera`, `OcrService` (ports); `OcrResult`; `ScanDraft`; extraction: `ParcelDataExtractor`, `PostalCodeExtractor`, `AddressExtractor`, `RecipientExtractor`, `FloorExtractor`, `label_layout.dart`; `ScanLog` + `ScanLogRepository` | `MobileScannerBarcodeCamera`, `CameraPackageLabelCamera`, `MlKitOcrService`, `deleteTempFile`, `ScanLogRepositoryImpl` | `ScannerPage` (creates cameras + cubit), `ScannerCubit`, `ScannerScreen` |
| parcels | `Parcel`, `ParcelDraft`, `ParcelStatus`, `ParcelValidator`, `parcel_status_rules.dart`, `floor.dart` (`floorRank`, `floorLabel`), `ParcelRepository` | `ParcelRepositoryImpl` | `ParcelConfirmationCubit/Screen` (create or edit), `ParcelDetailsCubit/Screen`, `parcel_form.dart` |
| buildings | `Building`, `BuildingMatcher`, `BuildingRepository` | `BuildingRepositoryImpl` | (used from parcel details for reassignment) |
| deliveries | `DeliveryBatch`, `DeliveryBatchRepository`, `DeliveryGroupingService`, `BuildingGroup`/`FloorGroup` | `DeliveryBatchRepositoryImpl` | `DashboardCubit/Screen`, `DeliveryGroupsCubit/Screen`, `DeliveryBatchCubit/Screen`, `active_batch_parcels.dart` |
| settings | — | — | `SettingsScreen` (static privacy text, link to batch deletion) |

Shared pure-Dart logic used across features:

- `core/utils/address_normalizer.dart`: `AddressNormalizer` compares Portuguese
  address parts. It uppercases, strips diacritics, expands street-type
  abbreviations (`R.` → `RUA`, `Av.` → `AVENIDA`, …), drops particles (`da`,
  `de`, `do`, …) and validates postal codes (`NNNN-NNN`, first digit 1–9). It is
  used only for comparison and keys, never to rewrite what the courier sees.
- `buildings/domain/building_matcher.dart`: building key (see
  [DOMAIN_MODEL](DOMAIN_MODEL.md#building-identity)).
- `parcels/domain/parcel_validator.dart`, `parcel_status_rules.dart`.
- `deliveries/domain/grouping/delivery_grouping_service.dart` (see
  [GROUPING_RULES](GROUPING_RULES.md)).
- The extractors in `scanning/domain/extraction/` (see
  [SCANNING_WORKFLOW](SCANNING_WORKFLOW.md)).

## Dependency injection (`lib/app/di.dart`)

`configureDependencies({AppDatabase? database})` registers the following in
`GetIt.instance`:

| Type | Lifetime | Implementation |
| --- | --- | --- |
| `AppDatabase` | singleton (closed on `getIt.reset()`) | `AppDatabase()`, or the injected database in tests |
| `ParcelRepository` | lazy singleton | `ParcelRepositoryImpl` |
| `BuildingRepository` | lazy singleton | `BuildingRepositoryImpl` |
| `DeliveryBatchRepository` | lazy singleton | `DeliveryBatchRepositoryImpl` |
| `ScanLogRepository` | lazy singleton | `ScanLogRepositoryImpl` |
| `DeliveryGroupingService` | lazy singleton | `DeliveryGroupingService(positions: …)`; street tables loaded from `assets/geo/` at start-up, `StreetPositions.empty` if loading fails |
| `ParcelDataExtractor` | lazy singleton | `const ParcelDataExtractor()` |
| `OcrService` | lazy singleton (disposed on reset) | `MlKitOcrService` |

Cubits are not registered. Each screen has a static `create(...)` factory that
builds its cubit from `getIt` and wraps the screen in a `BlocProvider`. Per-screen
platform objects are also created by their page: `ScannerPage` creates the
barcode and label cameras, so closing the screen releases them.

The app smoke test (`test/app/app_smoke_test.dart`) calls
`configureDependencies(database: AppDatabase(NativeDatabase.memory()))`. It
runs the real wiring against an in-memory database.

## Routing (`lib/app/router.dart`)

Named routes, resolved in `onGenerateRoute`. An unknown name, or a route whose
argument has the wrong type, is a programming error: it throws
`ArgumentError`.

| Route | Name | Argument | Screen |
| --- | --- | --- | --- |
| `Routes.dashboard` | `/` | — | `DashboardScreen` (initial route) |
| `Routes.scanner` | `/scanner` | — | `ScannerPage` (built from `getIt`: OCR service, extractor, parcel and scan-log repositories) |
| `Routes.confirmParcel` | `/parcel/confirm` | `ScanDraft` | `ParcelConfirmationScreen` |
| `Routes.parcelDetails` | `/parcel` | `String` parcel id | `ParcelDetailsScreen` |
| `Routes.groups` | `/groups` | — | `DeliveryGroupsScreen` |
| `Routes.batches` | `/batches` | — | `DeliveryBatchScreen` |
| `Routes.settings` | `/settings` | — | `SettingsScreen` |

When a scan completes, the scanner replaces itself with the confirmation screen
(`pushReplacementNamed(Routes.confirmParcel, arguments: draft)`).

## Errors

All failures that reach the UI are subtypes of the sealed `AppException`
(`core/errors/app_exception.dart`). Each subtype carries a pt-PT `message`:
`CameraPermissionDeniedException`, `CameraUnavailableException`,
`BarcodeNotRecognizedException`, `OcrFailureException`,
`DuplicateTrackingNumberException`, `IncompleteParcelException`,
`NoActiveBatchException`, `InvalidStatusChangeException`, `NotFoundException`,
`DatabaseException`, `ScanInterruptedException`.

Repositories and adapters throw only `AppException`s:

- `guardDb` / `guardDbStream` (`core/database/db_guard.dart`) wrap every
  repository call. They translate driver errors into `DatabaseException`. A
  UNIQUE violation on `parcels.tracking_number` becomes
  `DuplicateTrackingNumberException`. The diagnostic `detail` keeps the SQLite
  result code, operation and message, but **never the SQL text or bound
  values**, because those carry names and addresses. Non-`Exception` errors
  (e.g. `StateError` on a closed database) keep only their type name. The
  original stack trace is kept.
- Camera adapters map plugin errors to `CameraPermissionDeniedException` or
  `CameraUnavailableException`. The OCR adapter maps failures to
  `OcrFailureException`.

## Database

Drift over SQLite (`drift_flutter`). The file is `smart_delivery.sqlite` in the
app documents directory. Defined in `core/database/app_database.dart` and
`core/database/tables/`.

### Schema (version 2)

**delivery_batches**

| Column | Type | Notes |
| --- | --- | --- |
| id | TEXT PK | UUID v4 |
| name | TEXT | default `Entregas dd/MM/yyyy` (set by the UI) |
| delivery_date | TEXT | calendar day `yyyy-MM-dd` (`CalendarDayConverter`), read back as local midnight, so it never shifts with time zones |
| created_at | INTEGER | unix seconds |

**buildings**

| Column | Type | Notes |
| --- | --- | --- |
| id | TEXT PK | UUID v4 |
| street, building_number, postal_code, city | TEXT | display form, from the first parcel that created the building |
| entrance | TEXT NULL | |
| normalized_key | TEXT UNIQUE | `BuildingMatcher.keyFor` |

**parcels**

| Column | Type | Notes |
| --- | --- | --- |
| id | TEXT PK | UUID v4 |
| tracking_number | TEXT NULL, `UNIQUE COLLATE NOCASE` | case-insensitive uniqueness; many NULLs allowed |
| barcode_format | TEXT NULL | e.g. `code128`; null for manual entry |
| recipient_name, street, building_number, postal_code, city | TEXT | as confirmed by the courier |
| floor | TEXT NULL | canonical form (see DOMAIN_MODEL) |
| apartment, entrance | TEXT NULL | |
| neighbourhood | TEXT NULL | bairro, display form (added in v2) |
| status | TEXT | `ParcelStatus` enum name |
| scanned_at | INTEGER | unix seconds |
| requires_review | BOOLEAN | default false |
| batch_id | TEXT FK → delivery_batches.id | `ON DELETE CASCADE` |
| building_id | TEXT NULL FK → buildings.id | `ON DELETE SET NULL` |

Indexes: `parcels_batch_id_idx (batch_id)` and `parcels_building_id_idx
(building_id)`.

**scan_logs**

| Column | Type | Notes |
| --- | --- | --- |
| id | TEXT PK | UUID v4 |
| tracking_number | TEXT NULL | no address or name columns |
| scanned_at | INTEGER | unix seconds |
| scan_status | TEXT | `success`, `duplicate`, `barcodeFailed`, `ocrFailed`, `cancelled` |
| error_message | TEXT NULL | fixed codes only (see PRIVACY) |

**app_settings**

| Column | Type | Notes |
| --- | --- | --- |
| key | TEXT PK | `active_batch_id` is the only key in use |
| value | TEXT | |

### Conventions

- Ids are text UUID v4, generated by the repositories.
- Enums are stored by `name`. Renaming an enum value needs a data migration.
- DateTimes are stored with drift's default encoding: INTEGER unix time in
  whole seconds. Sub-second precision is dropped, and values are read back as
  local time. The exception is `delivery_date` (see above).
- Repositories return rows read back from the database, so callers always see
  the stored value.
- `beforeOpen` runs `PRAGMA foreign_keys = ON` on every open. It then deletes
  scan logs older than 30 days (`AppDatabase.scanLogRetention`). The cut-off
  uses the device clock (`DateTime.now`, injectable in tests). A wrong device
  clock can therefore purge logs early or keep them longer.
- Writes that touch more than one row run in one transaction: create/update
  parcel plus building resolution, batch delete plus orphan-building cleanup,
  and so on.

### Migrations

`schemaVersion` is 2. Version 2 adds the nullable `parcels.neighbourhood`
column (`if (from < 2) addColumn`); `test/core/database/app_database_test.dart`
upgrades a real v1 file and checks the column and existing rows. Version 1
was changed in place several times during development, before any release:
installs built before the v1 freeze must still be wiped.

Before the first release that changes the schema, take a schema snapshot with
`dart run drift_dev make-migrations` and add migration tests. This has not
been done yet (see [IMPLEMENTATION_STATUS](IMPLEMENTATION_STATUS.md)).

## Threading and responsiveness

- OCR runs in ML Kit's native pipeline. The Dart side awaits a platform-channel
  call, so recognition does not block the UI isolate.
- Barcode decoding runs natively in mobile_scanner.
- Drift runs SQLite queries on a background isolate (the `drift_flutter`
  default).
- Grouping runs on the UI isolate. It is O(n log n) and was tested with 600
  parcels.

## UI conventions

- Locale is fixed to `pt_PT`. `main()` calls `initializeDateFormatting('pt_PT')`.
- Strings are pt-PT literals in the widgets and in `AppException.message`.
  There is no ARB or `intl` message catalogue.
- Cubits never emit after `close()`. Screens that follow the active batch use
  `active_batch_parcels.dart`. It resubscribes to the batch's parcels whenever
  the active batch changes and drops callbacks from an old subscription.
