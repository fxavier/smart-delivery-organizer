# Implementation status

Branch `feat/mvp-integration`, with the `feat/scanner` branch merged.

Legend:

- `[x]` done and covered by automated tests
- `[ ]` not done
- `[~]` needs a real device: implemented and unit/widget-tested, but not yet
  verified on physical phones

Test counts are not tracked here; run `flutter test`.

## Done

### App and infrastructure
- [x] Feature-first structure (scanning, parcels, buildings, deliveries,
      settings) with domain ports and data adapters
- [x] get_it wiring (`lib/app/di.dart`) and named routes
      (`lib/app/router.dart`) for every screen, including the scanner
- [x] App smoke test: real DI and router on an in-memory database
- [x] Android debug build configuration (Kotlin 2.1.0, AGP 8.9.1, Gradle
      8.11.1, compileSdk 36, minSdk 23). A debug APK was built during
      foundation work, before the scanner merge.

### Data
- [x] Drift schema v1: delivery_batches, buildings, parcels, scan_logs,
      app_settings; FKs, indexes, `PRAGMA foreign_keys = ON`
- [x] Case-insensitive unique tracking number (check in transaction + NOCASE
      UNIQUE backstop)
- [x] Building resolution in the same transaction as the parcel write
- [x] Active batch: exactly one when any exist; deleting it promotes the
      newest remaining batch
- [x] Batch deletion cascades to parcels and removes orphan buildings
- [x] Scan-log purge after 30 days on database open
- [x] Driver errors translated to `AppException`, without SQL or bound
      values
- [x] Status transition rules enforced in the repository
      (`InvalidStatusChangeException`; same status is a no-op)

### Domain logic (pure Dart)
- [x] `AddressNormalizer`, `BuildingMatcher` (null key → never merged)
- [x] `ParcelValidator` (required fields, postal code format; warnings for
      missing tracking number or floor)
- [x] `parcel_status_rules`, with confirmations in the UI for "back to
      pending" and "returned"
- [x] Extraction: postal code, street and door number, recipient, floor,
      apartment, entrance, sender/recipient sections, warnings and
      `requiresReview`
- [x] Courier-typed floor canonicalised on save (`FloorExtractor.canonicalise`)
- [x] `DeliveryGroupingService`: Building → Floor → Parcel, total order,
      600-parcel test
- [x] Areas: Bairro (or postal zone) → Street → Building → Floor
- [x] Streets ordered by proximity inside each area, offline, for Coimbra
      district only (OpenStreetMap; 7 343 streets, 1 744 localities). Other
      districts keep the alphabetical order. Straight-line distance, not
      road distance. Coverage not yet checked against real labels.

### Scanning
- [x] Linear barcodes only; scan window; value validated as a tracking number
- [x] Duplicate detection against all batches
- [x] Manual tracking-number entry
- [x] One sequential camera queue; label camera closed after capture, on app
      pause and on screen close
- [x] On-device ML Kit OCR, off the UI isolate; temporary photo always
      deleted
- [x] Scan logs with fixed error codes only

### Screens (pt-PT)
- [x] Dashboard (active batch summary: parcels, buildings, pending,
      delivered, to review)
- [x] Scanner, parcel confirmation (create/edit), parcel details (status
      changes, building reassignment)
- [x] Delivery groups (search, status filter), batches (create, switch,
      delete), settings (privacy information)

## Needs a real device

- [~] Barcode reading of real DPD labels (read rate, scan window, torch)
- [~] Camera hand-over between mobile_scanner and the `camera` plugin,
      including app backgrounding at each step
- [~] Camera permission flows on Android and iOS (denial, re-enable in
      settings, return to app)
- [~] OCR quality on real labels (lighting, angle, damage)
- [~] Temporary photo removed from device storage after each scan
- [~] Performance with hundreds of parcels on a low-end Android phone
- [~] `flutter build apk --debug` after the scanner merge, and the first
      on-device run

## Not done / needs work

- [ ] **DPD barcode format confirmation.** The tracking pattern accepts `%`
      because DPD's main Code 128 value reportedly starts with `%`. This is
      UNVERIFIED. Check physical labels, then tighten or confirm
      `^[A-Z0-9%]{6,40}$`.
- [ ] **Extraction tuning on real DPD labels.** Known limits: a bare sender
      marker without a postal code can swallow the recipient; a phone line
      between name and street ends the recipient section; street and postal
      code on one line give no street; single-word names are rejected;
      streets without a listed street type (`Bairro`, `Lugar`, …) are not
      found. See [SCANNING_WORKFLOW §4.7](SCANNING_WORKFLOW.md#47-known-limits).
- [ ] **iOS build.** `flutter build ios --no-codesign` has not been verified.
      Signing (team, bundle id, provisioning) is not set up. The Podfile,
      `IPHONEOS_DEPLOYMENT_TARGET` and `MinimumOSVersion` all target iOS 15.5
      (ML Kit minimum), and `pod install` succeeds. The local build stops
      because Xcode 16.4 lacks the iOS 18.5 platform (environment blocker).
- [ ] **Android release signing.** The release build uses debug keys. The
      application id is the template default
      (`com.smartdelivery.smart_delivery_organizer`). The app label is
      "Smart Delivery". R8 keep-warnings for the unused non-Latin ML Kit
      recognisers are in `android/app/proguard-rules.pro`; the release APK
      builds.
- [ ] **Database encryption** (SQLCipher via `sqlcipher_flutter_libs`).
      Deliberately deferred for the pilot. See [PRIVACY](PRIVACY.md#6-storage-security-and-encryption-decision).
- [x] **Android backups** disabled (`allowBackup`, `fullBackupContent`,
      `dataExtractionRules`).
- [ ] **iOS backups.** Exclude the database from iCloud/device backups.
- [x] **Network and unused permissions** removed from the release manifest
      (`INTERNET`, `ACCESS_NETWORK_STATE`, `RECORD_AUDIO`, storage).
- [ ] **Offline device check.** Confirm OCR and barcode scanning on a device
      with no network (models are bundled).
- [ ] **Schema migration snapshot.** Run `dart run drift_dev make-migrations`
      and add migration tests before the first schema change after release.
      v1 was changed in place during development: wipe dev installs from
      earlier builds.
- [ ] **Localisation framework.** UI strings are inline pt-PT literals. There
      are no ARB files or `AppLocalizations`.
- [ ] **Single-parcel deletion** and an approved **retention policy** for
      parcel data. Today deletion is manual and per batch.
- [ ] **GDPR prerequisites** (DPIA, lawful basis, retention approval,
      data-subject request handling). See [PRIVACY §8](PRIVACY.md#8-gdpr-what-is-still-needed).
- [ ] Manual building reassignment is replaced when the parcel's details are
      edited later (`updateDetails` re-resolves the building). Decide whether
      that is intended.
- [ ] The settings screen shows the version as a hard-coded `0.1.0` (no
      package-info lookup).
- [ ] `pubspec.yaml` description is still the template ("A new Flutter
      project.").
