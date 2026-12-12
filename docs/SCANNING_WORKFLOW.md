# Scanning workflow

A scan is a sequence: **barcode → (optional) label photo → on-device OCR →
rule-based extraction → confirmation form → save.** Until the courier saves
the confirmation form, the parcel exists only in memory. Scan logs are the
only thing written during scanning.

Code:

- `lib/features/scanning/presentation/` — `ScannerPage`, `ScannerCubit`,
  `ScannerState`, `ScannerScreen`
- `lib/features/scanning/domain/camera/` — ports `BarcodeCamera`, `LabelCamera`
- `lib/features/scanning/data/` — `MobileScannerBarcodeCamera`,
  `CameraPackageLabelCamera`, `MlKitOcrService`, `deleteTempFile`
- `lib/features/scanning/domain/extraction/` — extractors (pure Dart)
- `lib/features/parcels/presentation/parcel_confirmation_*` — form and save

## 1. Barcode

The scanner uses `mobile_scanner` 7.5.1 with `autoStart: false` and
`DetectionSpeed.noDuplicates`. The cubit starts and stops it explicitly, so it
can hand the camera over to the label camera.

**Linear symbologies only:** Code 128, Code 39, Code 93, Codabar, EAN-13,
EAN-8, ITF-14, UPC-A, UPC-E. 2D codes (QR, Data Matrix, PDF417) are excluded
on purpose, because they can carry the recipient's address.

**Scan window.** Detection is limited to a centred band, 80 % of the preview
width and half as tall (at most 80 % of the preview height). The same
rectangle (`scanWindowFor`) is drawn as the on-screen frame, so the courier
scans what the frame shows. A torch toggle ("Lanterna") is available while
scanning.

**Value validation.** A decoded value is accepted only as a tracking number:

```
trim → uppercase → must match ^[A-Z0-9%]{6,40}$
```

(`parseTrackingNumber` in `scanner_cubit.dart`). Spaces and punctuation
are rejected, so text that looks like an address never passes. The value is
stored as read. **It is never parsed for address data.**

- `%` is allowed because DPD's main Code 128 value is reportedly a
  28-character string that starts with `%` and embeds a postal code.
  **UNVERIFIED:** confirm the real DPD barcode format on physical labels
  before relying on it. Even if a postal code is embedded, the app does not
  read it.
- A rejected value shows "Código lido não parece um número de seguimento." The
  value is discarded. It is logged once per distinct value per session (as
  `barcodeFailed` / `not_a_tracking_number`). Only an in-memory hash is kept
  for de-duplication, never the text.
- A per-frame decode error is logged once per session (`barcodeFailed` /
  `decode_error`).

**Duplicates.** Each accepted value is looked up with
`ParcelRepository.findByTrackingNumber`. The lookup is case-insensitive and
covers all batches. If the tracking number already exists, the screen shows
"A encomenda {n} já foi registada." with "Ler outra encomenda" and "Introduzir
manualmente", and a `duplicate` scan log is written. A value already handled
in the current session is ignored if it is read again.

**Manual entry.** "Introduzir manualmente" opens a dialog ("Número de
seguimento"). It applies the same validation. An invalid value shows
"Introduza entre 6 e 40 letras ou algarismos.". A read already in progress
shows "Aguarde — leitura em curso.". Manual entries have no barcode format.

After a valid, new tracking number ("Código lido: {n}"), the courier chooses
one of:

- **Fotografar etiqueta**: take a label photo for OCR;
- **Continuar sem foto**: go to the form with only the tracking number;
- **Ler outra encomenda**: drop this parcel (logged `cancelled`; it can be
  scanned again).

## 2. One camera at a time

The barcode camera (mobile_scanner) and the label camera (`camera` package)
cannot hold the device camera at the same time. `ScannerCubit` runs **every
camera operation through one sequential queue**: barcode start/stop, label
open/capture/close, and disposal.

- Opening the label camera first stops mobile_scanner fully. It then
  initialises the label camera, all inside one queued operation.
- The label camera is closed (controller disposed) **right after the photo is
  taken**, whether or not the capture succeeded.
- When the app goes to the background (`paused`/`hidden`), the cubit releases
  whichever camera is held. A label camera that is still opening is closed as
  soon as its open completes. When the app returns (`resumed`), barcode
  scanning restarts if it was active.
- Closing the screen logs an in-progress parcel as `cancelled`. It then closes
  the label camera and disposes the barcode camera, after any camera operation
  in flight has finished.
- Every queued operation checks again, inside the queue, that its state is
  still current (not paused, cancelled or closed). If not, it releases the
  camera instead of continuing.
- While the label camera is opening, the photo is being taken or OCR is
  running, the screen offers no actions.
- Barcode `start()` calls that overlap are joined. A `stop()` waits for an
  in-flight start, so a stop never overtakes a start on the platform side.

### Permissions and camera errors

Plugin errors are mapped to two exceptions:

- `CameraPermissionDeniedException`: "Sem acesso à câmara. Autorize a câmara
  nas definições do telemóvel." It is not recoverable in-app (no "Tentar
  novamente"), and manual entry stays available.
- `CameraUnavailableException`: "Não foi possível iniciar a câmara." It offers
  "Tentar novamente".

If the label camera fails after a tracking number was read, the tracking
number is kept, and the courier can retry or use "Continuar sem foto".

Platform limitations:

- **iOS** shows the system camera prompt only once. After a denial, the app
  cannot ask again, and the courier must enable the camera in the iOS
  Settings app. The app has no button that opens Settings. When the app
  returns to the foreground after a permission failure during barcode
  scanning, it retries the scanner automatically. A permission failure on the
  label camera is not retried automatically, but "Continuar sem foto" still
  works.
- **Android** can show the prompt again after a denial, until the user picks
  "don't ask again". After that, the Settings path above applies.
- These flows have not been verified on physical devices yet.

## 3. Label photo and OCR

- The label camera uses the back camera at `ResolutionPreset.veryHigh` with
  audio disabled. "Tirar foto" writes a JPEG to a temporary file through the
  `camera` plugin.
- `MlKitOcrService` runs Google ML Kit Text Recognition with the **Latin
  script, on-device model** (`com.google.mlkit:text-recognition` on Android,
  `GoogleMLKit/TextRecognition` on iOS). Recognition runs in ML Kit's native
  pipeline, **off the Flutter UI isolate**. Dart only awaits a platform-channel
  call, so the UI stays responsive ("A ler a etiqueta…").
- **The temporary photo is always deleted** after OCR: on success, on OCR
  failure, on an extractor bug, and when the screen closes during capture.
  Deletion is best-effort. A file that is already missing counts as deleted.
- OCR output is mapped to `OcrResult` (full text, blocks, lines, bounding
  boxes, line confidence). **Line confidence is reported by ML Kit on Android
  only.** On iOS it is null, so **iOS never produces the low-confidence
  warning.**
- An OCR failure does not lose the parcel. The form opens with only the
  tracking number, and an `ocrFailed` log records the exception type name.
- The raw OCR text is shown on the confirmation form ("Texto original (OCR)")
  so the courier can check it. It is not saved.

## 4. Extraction (rule-based, pure Dart)

`ParcelDataExtractor.extract(OcrResult)` returns `ExtractedParcelData`.
Extraction is deterministic. **A field that is not found is null, never
guessed.** Each missing or uncertain field adds an `ExtractionWarning` with a
pt-PT message. **Any warning sets `requiresReview`.**

Input lines are the non-blank OCR lines, in block order. Each line carries its
block index, the block's area and the line confidence. If there are no
blocks, the lines of the full text are used.

Order of work: **recipient postal code → street line above it → name line
above the street → floor/apartment/entrance from the text after the door
number and the lines between street and postal code.**

### 4.1 Sender / recipient sections (`label_layout.dart`)

| Role | Markers (case-insensitive, at line start) |
| --- | --- |
| recipient | `Destinatário`, `Recipient`, `Entregar a`, `Ship to`, `Deliver to`; `Para`/`To` only with a colon or alone on the line |
| sender | `Remetente`, `Expedidor`, `Sender`, `Shipper`, `Devolver a`, `Return to`; `De`/`From` only with a colon or alone on the line |

- A marked section starts at its marker line. It runs, across OCR blocks,
  until its own postal-code line or the next marker.
- If the marker line already carries a name (`Remetente: Loja Lda`), the next
  line must be an address line (street or postal code). Otherwise the section
  is that line alone.
- A section that reaches neither its own postal line nor another marker ends
  at the end of the marker's OCR block. Without blocks, it ends right after
  the marker line.
- Unmarked lines have role *unknown*.

### 4.2 Postal code and city (`postal_code_extractor.dart`)

- Pattern: 4 digits, then a separator (`-`, en/em dash, optionally spaced, or
  one space), then 3 digits. The match must not touch other letters or digits.
  The first digit must be 1–9.
- The space-separated form (`1000 001`) is rejected when the line has a phone
  marker (`Tel`, `Telef`, `Telefone`, `Tlm`, `Tlf`, `Telemóvel`, `Phone`,
  `Contacto`) or other digits right before or after it.
- OCR `O` is read as `0` only in the dashed form, and only with at least four
  real digits.
- City = the text after the code on the same line, trimmed. It must contain a
  letter, otherwise it is null.
- **Selection:** codes in a recipient section win. Without one, codes outside
  sender sections are used. If they all have the same value, that code is
  taken. If they differ, the code in the uniquely largest OCR block is taken,
  else the last one. Either way the result is flagged ambiguous ("Morada
  ambígua — confirme").

### 4.3 Street and door number (`address_extractor.dart`)

- A street line must **start with a street type**: `Rua`, `Avenida`,
  `Travessa`, `Largo`, `Praça`, `Estrada`, `Alameda`, `Beco`, `Calçada`,
  `Urbanização`, `Quinta`, `Rotunda`, or one of their abbreviations (`R.`,
  `Av.`, `Avda`, `Tv.`, `Trav.`, `Lg.`, `Pç.`, `Pr.`, `Est.`, `Al.`, `Bc.`,
  `Calc.`, `Urb.`, `Qta.`, `Rot.`, …).
- With a postal line, the street is the **nearest street line above it,
  within 4 lines**. The search stops at a marker or at another postal line.
  Without a postal line, the last street line of the recipient section (or
  outside sender sections) is used. It is flagged ambiguous if several
  different streets qualify.
- Door number: the first number after the street type. It may be preceded by
  `n.º`, `nº`, `nr.`, `lote`, `lt.`. Ranges (`12-14`) and a letter suffix
  (`100A`, `100 A`) are kept. A number followed by `de/do/da/dos/das` belongs
  to the street name (`Rua 1 de Maio`). `s/n` means no door number.
- The street is the text before the door number. The text after it (minus
  the entrance) is the *remainder*, where the floor usually is.
- **Door/floor ambiguity** (`ambiguousNumber`) flags both door number and
  floor ("Número de porta ou andar ambíguo — confirme"). It is raised when the
  remainder starts with a side word (`Rua X 2 Dto`: is 2 the door or the
  floor?), when it has a stray single letter, or when it has bare numbers
  that no floor rule explains (`Rua X 10 3 A`).
- Entrance: `Entrada X`, `Bloco X`, `Ent. X`, `Bl. X` (1–3 letters or
  digits) become `Entrada X` / `Bloco X`. It is taken from the street
  remainder, else from the lines between street and postal code.

### 4.4 Recipient name (`recipient_extractor.dart`)

Candidates, in priority order:

1. The text after a recipient marker on the marker line, or one of the two
   lines after the marker;
2. The nearest acceptable line at most two lines above the street line. The
   search stops at a marker or a postal line.

If both candidates exist and differ, the first is used, flagged ambiguous
("Destinatário ambíguo — confirme").

A line is accepted as a name only if it has **at least two words**, no
digits, `:` or `@`, no carrier or label words (`DPD`, `Pickup`, `Predict`,
`Classic`, `kg`, `Tel`, `NIF`, `NIPC`, `Ref`, `CTT`, `GLS`, `UPS`, `SEUR`,
`Nacex`, `email`, `Portugal`, …), is not a marker or street line, and is not
an all-caps code made of short words.

### 4.5 Floor and apartment (`floor_extractor.dart`)

`FloorExtractor.extract` reads the street remainder and each line between
the street and the postal code. The first floor found wins. Different floors
in different fragments add "Andar ambíguo — confirme". Different apartments
add "Porta ambígua — confirme".

| Text on label | Floor | Apartment |
| --- | --- | --- |
| `Cave`, `1ª Cave` | `CAVE` | |
| `2.ª Cave`, `Piso -2` | `CAVE2` | |
| `Piso -1`, `Andar -1` | `CAVE` | |
| `R/C`, `RC`, `Rés do Chão` | `RC` | |
| `Loja` / `Sobreloja` | `LOJA` / `SOBRELOJA` | |
| `3º`, `3.º Andar`, `3 Andar`, `Andar 3`, `Piso 3`, `3 Esq` | `3` | |
| `Esq`, `Esquerdo/a` | | `ESQ` |
| `Dto`, `Dt`, `Dta`, `Dir`, `Direito/a` | | `DTO` |
| `Frente`, `Frt`, `Fte` / `Trás` | | `FRENTE` / `TRAS` |
| `Fração B`, `Apto 3B`, `Ap. 2` | | `B`, `3B`, `2` |
| `3º A` | `3` | `A` |

A bare number on the label (`Rua X 10 3`) is **not** read as a floor.

**Courier-typed floor.** On save, `ParcelConfirmationCubit` passes the floor
field through `FloorExtractor.canonicalise`. A bare number is a floor there
(`3` → `3`, `0` → `RC`, `-1` → `CAVE`, `-2` → `CAVE2`). Recognised text is
canonicalised (`R/C` → `RC`, `2 Esq` → floor `2`, apartment `ESQ`).
Unrecognised text is kept uppercased. Blank means unknown. An apartment typed
in its own field takes precedence over one found in the floor text.

### 4.6 Warnings

| Warning (pt-PT) | Kind | Field |
| --- | --- | --- |
| Destinatário não encontrado / Rua não encontrada / Número de porta não encontrado / Código postal não encontrado / Localidade não encontrada | missing | respective field |
| Morada ambígua — confirme | ambiguous | postal code or street |
| Número de porta ou andar ambíguo — confirme | ambiguous | door number and floor |
| Andar ambíguo — confirme | ambiguous | floor |
| Porta ambígua — confirme | ambiguous | apartment |
| Destinatário ambíguo — confirme | ambiguous | recipient |
| Confiança baixa na leitura | lowConfidence | none (banner) |

The low-confidence warning fires when any line used (postal, street, name or
detail lines) has confidence below **0.6**. This happens on Android only (see
§3).

On the form, a field warning disappears once the courier edits that field.
The `requiresReview` flag set by extraction stays on the parcel ("Requer
revisão") unless the courier clears "Marcar para revisão".

### 4.7 Known limits

These are known behaviours of the current heuristics. They need tuning
against real DPD labels.

- **A sender marker alone on its line, with no sender postal code, can
  swallow the recipient.** The sender section runs until the next marker or
  its own postal line. If the sender address has no postal code, the section
  can extend into the recipient's lines, and the recipient's postal code is
  then skipped as sender data.
- **A phone-number line between the recipient name and the street can end the
  recipient section early.** The name or address may then be missed or
  attributed wrongly.
- **Street and postal code on the same line give no street.** The street
  search starts on the line above the postal line.
- **Single-word names are rejected** (a name line needs at least two words).
  The recipient is then left empty with a "Destinatário não encontrado"
  warning.
- Streets that do not start with a listed street type (e.g. `Bairro`,
  `Lugar`, `Sítio`) are not recognised.
- The street must be within 4 lines above the postal code.
- ML Kit can split one printed address across several OCR blocks. For that
  reason, sections are not bounded by OCR blocks except as the last resort
  described in §4.1.

## 5. Confirmation and save

- Extracted values pre-fill the form. Field warnings appear on their fields.
  When there is any extraction warning, a banner ("Verifique os dados lidos
  da etiqueta.") appears at the top. It lists the warnings that have no
  field, such as low confidence.
- `ParcelValidator`: recipient, street, door number, postal code and city are
  required, and the postal code must be `NNNN-NNN`. These errors block saving
  and are shown after the first save attempt. A missing tracking number or
  floor only produces a warning.
- Save canonicalises the floor and inserts the parcel into the **active
  batch**. Without an active batch, the save fails with "Crie ou selecione um
  lote de entregas primeiro.". The building is resolved in the same
  transaction. A duplicate tracking number fails with
  `DuplicateTrackingNumberException`.
- Once the save has started, it completes even if the screen is closed. Only
  the UI update is skipped.

## 6. Scan logs written

| Event | status | error_message |
| --- | --- | --- |
| Label read and extracted, or "Continuar sem foto" | `success` | — |
| Tracking number already registered | `duplicate` | — |
| Decoded value is not a tracking number (once per value per session) | `barcodeFailed` | `not_a_tracking_number` |
| Decoder error (once per session) | `barcodeFailed` | `decode_error` |
| OCR or extraction failed | `ocrFailed` | `ocr_failed:<ExceptionType>` |
| Parcel abandoned mid-workflow (screen closed, "Ler outra encomenda") | `cancelled` | — |

Rows carry the tracking number when there is one. They never carry names,
addresses or OCR text. A failure to write a log never blocks the scan.
