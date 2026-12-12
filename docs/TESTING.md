# Testing

## Running

```bash
flutter analyze      # lints: flutter_lints + strict-casts, strict-raw-types, unawaited_futures, …
flutter test         # all tests; prints the current count
flutter test test/features/scanning   # one folder
```

No test needs camera hardware, a device or network access. All tests run on
the host Dart VM. For the current number of tests, see the output of
`flutter test`. This document does not track the count.

`analysis_options.yaml` excludes `**/*.g.dart`. It enables `strict-casts`,
`strict-raw-types`, and the lints `prefer_const_constructors`,
`prefer_final_locals`, `require_trailing_commas`,
`always_declare_return_types` and `unawaited_futures`.

## Test layers

`test/` mirrors `lib/`.

| Layer | What | Tools | Files |
| --- | --- | --- | --- |
| Unit (pure Dart) | Normaliser, matcher, validator, status rules, extractors, grouping | `flutter_test` | `core/utils/address_normalizer_test.dart`, `buildings/domain/building_matcher_test.dart`, `parcels/domain/parcel_validator_test.dart`, `parcels/domain/parcel_status_rules_test.dart`, `scanning/domain/extraction/*_test.dart`, `deliveries/domain/grouping/delivery_grouping_service_test.dart` |
| Repository / database | Real drift + SQLite on an **in-memory database** (`NativeDatabase.memory()`), with FKs, UNIQUE/NOCASE, transactions, cascade, active-batch promotion, error translation, 30-day scan-log purge | `flutter_test`, `TestClock` (`test/core/database/test_clock.dart`, deterministic whole-second clock) | `core/database/*_test.dart`, `*/data/*_repository_test.dart`, `parcels/data/parcel_repository_smoke_test.dart` |
| Adapter mapping | Pure mapping code in the platform adapters: ML Kit result → `OcrResult`, camera/mobile_scanner errors → `AppException`, barcode capture → `DetectedBarcode`, temp-file deletion | `flutter_test`, `mocktail` fakes | `scanning/data/ml_kit_ocr_service_test.dart`, `scanning/data/camera/*_test.dart`, `scanning/data/temp_file_test.dart` |
| Cubit | State sequences and side effects of each screen's cubit, against mocked ports | `bloc_test`, `mocktail` | `*/presentation/*_cubit_test.dart` (scanner, confirmation, details, dashboard, groups, batches) |
| Widget | Screens driven by real cubits over mocked or fake repositories (the scanner screen uses a `MockCubit`): text, actions, navigation, dialogs | `flutter_test`, `bloc_test`, `mocktail` | `*/presentation/*_screen_test.dart`, `settings/presentation/settings_screen_test.dart` |
| App smoke | Real `configureDependencies`, router and repositories on an in-memory database. Boots to the dashboard, creates the first batch, checks that "Digitalizar encomenda" appears | `flutter_test` | `test/app/app_smoke_test.dart` |

### What the scanner tests cover without hardware

`ScannerCubit` receives `BarcodeCamera`, `LabelCamera`, `OcrService`,
`ParcelDataExtractor`, the repositories and the file-delete function through
its constructor, so the cubit tests replace all of them with mocks. The tests
cover the camera queue order (barcode stopped before the label camera opens),
lifecycle pause/resume, closing mid-workflow, duplicates, tracking-number
validation, temporary-photo deletion on every path, and the scan logs
written.

`ScannerScreen` takes the camera previews as builder functions, so widget
tests render placeholders instead of platform views.

### Notes for writing tests

- Drift does real asynchronous work, and that work does not complete inside
  the widget tester's fake clock. Database-backed widget tests (see the app
  smoke test) wrap database work in `tester.runAsync` and pump frames
  explicitly. `pumpAndSettle` would wait forever on progress indicators.
- Reset `getIt` between tests that call `configureDependencies`
  (`getIt.reset()` also closes the database).
- Repositories accept an injected `clock` and `newId`, so tests can be
  deterministic.
- Grouping tests include input-order independence and a 600-parcel case with
  a generous time bound (< 2 s) that guards against O(n²) behaviour.

## What still needs a real device

The tests prove the Dart logic and the wiring. They cannot prove the
following, which must be checked by hand on physical Android and iOS phones
(see [IMPLEMENTATION_STATUS](IMPLEMENTATION_STATUS.md)):

- **Barcode reading** of real DPD labels: symbology, read rate, scan-window
  behaviour, torch. Also whether the value passes `^[A-Z0-9%]{6,40}$`.
- **Camera hand-over** between mobile_scanner and the `camera` plugin on real
  hardware. This includes backgrounding the app during each step, and
  repeated scans in a row.
- **Permission flows**: first prompt, denial, re-enabling in system settings
  and returning to the app, on both platforms.
- **OCR quality and extraction accuracy** on real labels, including lighting,
  angle, creased labels, and the known limits in
  [SCANNING_WORKFLOW §4.7](SCANNING_WORKFLOW.md#47-known-limits).
- That the temporary photo file is actually gone from the device after each
  scan.
- Performance with a realistic batch (hundreds of parcels) on a low-end
  Android phone.
- `flutter build apk --debug` and `flutter build ios --no-codesign`. The iOS
  build has not been verified.
