# Smart Delivery Organizer

An offline-first Flutter app for parcel couriers in Portugal. The courier scans a
parcel's barcode, photographs the label, and the app reads the recipient and
address on the device (OCR). After the courier confirms the data, the parcel is
saved to a local database and grouped for delivery as **Building → Floor →
Parcel**.

- Everything runs on the phone. The app's own code makes no network calls and
  has no server, account or analytics. See [docs/PRIVACY.md](docs/PRIVACY.md)
  for what the bundled Google ML Kit libraries include.
- The UI is in European Portuguese (pt-PT). Strings are written inline; there
  is no localisation framework yet.
- Status: MVP, pilot stage. See
  [docs/IMPLEMENTATION_STATUS.md](docs/IMPLEMENTATION_STATUS.md).

## Documentation

| Document | Contents |
| --- | --- |
| [docs/DOCUMENTACAO_TECNICA.md](docs/DOCUMENTACAO_TECNICA.md) | Technical overview of the whole system (pt-PT); start here |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Layers, features, dependency injection, routing, database schema |
| [docs/DOMAIN_MODEL.md](docs/DOMAIN_MODEL.md) | Entities, invariants, status rules, building identity |
| [docs/SCANNING_WORKFLOW.md](docs/SCANNING_WORKFLOW.md) | Barcode, label photo, OCR, extraction heuristics and their limits |
| [docs/GROUPING_RULES.md](docs/GROUPING_RULES.md) | How a batch is grouped and ordered for delivery |
| [docs/TESTING.md](docs/TESTING.md) | Test layers, how to run them, what still needs a real device |
| [docs/PRIVACY.md](docs/PRIVACY.md) | Personal data handled, retention, encryption decision, GDPR notes |
| [docs/IMPLEMENTATION_STATUS.md](docs/IMPLEMENTATION_STATUS.md) | Done / not done / needs a device |
| [CONTEXT.md](CONTEXT.md) | Glossary of domain terms |

## Toolchain

The toolchain is pinned. Newer drift and bloc_test releases need a newer Dart
SDK than 3.7, so the SDK and those two packages are pinned together. Do not
upgrade one without the others.

| Tool | Version | Why |
| --- | --- | --- |
| Flutter | 3.29.3 (stable) | Pinned; newer drift and bloc_test releases need a newer SDK |
| Dart | 3.7.2 (`sdk: ^3.7.2`) | Ships with Flutter 3.29.3 |
| drift / drift_dev | 2.29.0 | Later releases need a newer SDK |
| bloc_test | 10.0.1 (`^10.0.0`) | Later releases need a newer SDK |

Android:

| Setting | Value | Why |
| --- | --- | --- |
| Kotlin Gradle plugin | 2.1.0 | mobile_scanner 7.5.1 uses the Kotlin 2 `compilerOptions` DSL |
| Android Gradle Plugin | 8.9.1 | Required by androidx.camera 1.6.1 |
| Gradle | 8.11.1 | Wrapper in `android/gradle/wrapper` |
| NDK | 27.0.12077973 | Required by the camera and ML Kit plugins (`android/app/build.gradle.kts`) |
| compileSdk | 36 | Required by androidx.camera 1.6.1 |
| minSdk | 23 | ML Kit and mobile_scanner |
| Java/JVM target | 11 | `android/app/build.gradle.kts` |

iOS: the Podfile, `IPHONEOS_DEPLOYMENT_TARGET` and `MinimumOSVersion` all
target 15.5, the minimum for Google ML Kit. The iOS build has not been
verified yet.

Camera permission:

- Android: `android.permission.CAMERA` in `android/app/src/main/AndroidManifest.xml`
  (`android.hardware.camera` is declared `required="false"`).
- iOS: `NSCameraUsageDescription` in `ios/Runner/Info.plist`:
  "A câmara é usada para ler o código de barras e a etiqueta das encomendas. As
  imagens são processadas apenas no telemóvel."

Main runtime dependencies (resolved versions from `pubspec.lock`):
mobile_scanner 7.5.1 (barcodes), camera 0.11.2+1 (label photo),
google_mlkit_text_recognition 0.15.0 (OCR), drift 2.29.0 + drift_flutter 0.2.7
(SQLite), flutter_bloc 9.1.2, get_it 9.3.0, equatable 3.0.0, uuid 4.7.0,
intl 0.19.0. Test: bloc_test 10.0.1, mocktail 1.0.5.

## Commands

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # after changing drift tables
flutter analyze
flutter test
flutter run                         # needs a physical device for the camera
flutter build apk --debug
flutter build ios --no-codesign
```

Street positions for Coimbra district (`assets/geo/*.tsv`) are committed. To
rebuild them from a newer OpenStreetMap extract (needs `pip install osmium
shapely`):

```bash
curl -LO https://download.geofabrik.de/europe/portugal-latest.osm.pbf
python3 tool/geo/build_coimbra_streets.py portugal-latest.osm.pbf
```

The generated `lib/core/database/app_database.g.dart` is committed. Run
`build_runner` only after you change a table or the database class.

## Development database

Schema version 1 was changed in place several times before any release. If a
development install was built from an earlier commit, **uninstall the app (or
clear its data)** before you run the current build. There is no migration from
those intermediate v1 layouts.

## Repository layout

```
lib/
  main.dart            app entry: pt_PT date formatting, DI, runApp
  app/                 MaterialApp, get_it registrations (di.dart), named routes (router.dart)
  core/                database (drift), errors (AppException), AddressNormalizer, shared widgets
  features/
    scanning/          barcode + label camera, OCR, extraction, scan logs
    parcels/           parcel model, validation, status rules, confirmation/details screens
    buildings/         building model, BuildingMatcher, repository
    deliveries/        batches, grouping service, dashboard, groups and batch screens
    settings/          privacy information screen
test/                  mirrors lib/; test/app holds the app smoke test
```
