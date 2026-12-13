# Privacy

This document is for developers and for the pilot's privacy reviewer. It
describes what the app does with personal data **as implemented**, what was
decided, and what is still open. It is not a legal assessment.

## Summary

- All processing happens on the phone. The app has no backend, account, sync,
  export, or analytics/crash-reporting SDK, and its own code makes no network
  calls. Bundled Google ML Kit libraries are an exception to check (see
  [§5](#5-third-party-libraries-and-network)).
- Label photos are temporary and are deleted right after OCR.
- The database is **not encrypted** in the pilot. It relies on the operating
  system's app sandbox and on device lock and encryption.
- **Offline operation does not by itself make the app GDPR-compliant.** See
  [§8](#8-gdpr-what-is-still-needed).

## 1. Personal data handled

| Data | Where | Kept |
| --- | --- | --- |
| Recipient name, street, door number, postal code, city, floor, apartment, entrance | `parcels` table | Until the courier deletes the batch |
| Tracking number (identifies a shipment, and so indirectly a person) | `parcels`, `scan_logs` | Parcels: until batch deletion. Scan logs: 30 days |
| Delivery status, scan time, review flag | `parcels` | Until batch deletion |
| Building address (street, number, postal code, city, entrance), derived from parcels | `buildings` | Until no parcel references it and a batch is deleted |
| Label photo | Temporary file from the `camera` plugin | Seconds: deleted right after OCR |
| OCR text of the label | Memory only; shown in "Texto original (OCR)" on the confirmation form | Not stored |
| Barcode values that are not tracking numbers | Not stored; an in-memory hash is kept for the scanner session only | Not stored |

The app does not collect the courier's identity, location, contacts, or
device identifiers.

## 2. Data minimisation in the scanning flow

- **Only linear barcodes** are decoded. QR, Data Matrix and PDF417 are
  excluded because they can encode the recipient's address.
- A decoded value is accepted only if it looks like a tracking number
  (`^[A-Z0-9%]{6,40}$`, no spaces or punctuation). **It is never parsed for
  address data.** Other values are discarded.
- **Photos are not retained.** The temporary photo is deleted on every path:
  after OCR, after an OCR or extraction failure, and when the screen is
  closed mid-capture.
- OCR runs **on-device** (ML Kit Latin model, bundled). Images are not
  uploaded.
- Nothing is saved until the courier confirms the parcel.

## 3. Logs and error details

- **Scan logs hold no address data**: id, optional tracking number,
  timestamp, status, and an error code. Error codes are fixed strings
  (`not_a_tracking_number`, `decode_error`, `ocr_failed:<ExceptionType>`).
  They never contain decoded text, OCR text or exception messages.
- Scan logs older than **30 days** are deleted every time the database opens.
  The cut-off uses the device clock, so a wrong clock shifts the purge.
- `DatabaseException.detail` keeps the SQLite result code, operation and
  message, **never the SQL statement or bound values** (those would contain
  names and addresses). Other failures keep only the error type name. The
  app writes no log files and does not print data to the console.

## 4. Deletion and retention

- **Deleting a batch** ("Lotes de entregas" → "Apagar lote", also reachable
  from Definições → "Apagar dados") deletes the batch, **all its parcels**
  (FK cascade) and **every building no longer referenced by any parcel**, in
  one transaction.
- There is no automatic retention for parcels. They stay until the courier
  deletes the batch. A retention period for parcel data has not been decided
  (see §8).
- There is no delete action for a single parcel. One recipient's data can be
  removed only by deleting the whole batch, or overwritten by editing the
  parcel.
- Uninstalling the app removes its database and files (but see iOS backups,
  §6).
- SQLite can leave deleted data in free pages until they are reused. The
  database does not run `VACUUM` or `secure_delete`.

## 5. Third-party libraries and network

The app's own code has no network calls. `di.dart` registers only local
services. Street positions come from tables bundled in the app
(`assets/geo/`, © OpenStreetMap contributors, ODbL): addresses are looked up
on the phone and never sent anywhere. However:

- The main `AndroidManifest.xml` requests `CAMERA` and removes (with
  `tools:node="remove"`) the permissions that libraries would otherwise merge
  in: `INTERNET` and `ACCESS_NETWORK_STATE` (from ML Kit's
  `com.google.android.datatransport:transport-backend-cct`), `RECORD_AUDIO`
  and the external-storage permissions (from the `camera` plugin). The merged
  release manifest requests only `CAMERA`. The debug and profile manifests
  still add `INTERNET` for Flutter tooling.
- As we understand Google's ML Kit documentation, the APIs may contact Google
  servers and send usage and performance metrics, but not the images or the
  recognised text. This was not verified for this project. The reviewer
  should confirm it against Google's current ML Kit data disclosure. Without
  `INTERNET` on Android such metrics cannot be sent. The ML Kit models are
  bundled in the APK, so OCR and barcode scanning should work without the
  network, but this **has not been tested on a device yet**. iOS has no
  network permission to remove.
- The app never records audio (`enableAudio: false`).

## 6. Storage security and encryption decision

**Decision for the pilot: the database is not encrypted.**

- The SQLite file `smart_delivery.sqlite` lives in the app's documents
  directory. It is protected by the OS app sandbox, and by device encryption
  when the phone has a lock screen.
- Encryption (SQLCipher) was deferred because it adds native build complexity
  (custom SQLite build, iOS/Android linking) to a pilot whose build is not yet
  verified on devices.
- **Recommendation:** before wider rollout, or wherever phones are shared
  between couriers, move to SQLCipher (`drift` with `sqlcipher_flutter_libs`).
  Keep the key in the platform keystore/keychain. Pilot devices should
  require a screen lock.

**Backups.** Android: the manifest sets `android:allowBackup="false"` and
`android:fullBackupContent="false"`, and `dataExtractionRules`
(`res/xml/data_extraction_rules.xml`) excludes every domain from both cloud
backup and device-to-device transfer (Android 12+). **iOS (open item):**
files in the documents directory are included in iCloud/device backups by
default, so the database can leave the phone. Before the pilot, exclude it
(`NSURLIsExcludedFromBackupKey`) or move it to a non-backed-up location.

## 7. What the courier is told

- Camera permission text (iOS `NSCameraUsageDescription`): "A câmara é usada
  para ler o código de barras e a etiqueta das encomendas. As imagens são
  processadas apenas no telemóvel."
- Definições → Privacidade: "Funciona sem internet — Todos os dados ficam
  apenas neste telemóvel. Nada é enviado para servidores." and "Fotografias
  das etiquetas — As imagens são lidas no telemóvel e apagadas logo após a
  leitura do texto (OCR)."
  The first statement is accurate for the app's own data. Check it against
  §5 before the pilot.

## 8. GDPR: what is still needed

Processing recipients' names and addresses is processing of personal data
under the GDPR, whether or not it leaves the phone. Offline operation reduces
risk but **does not by itself make the app compliant**. Before the pilot, the
controller (the delivery company or the courier's employer) still needs:

- a **lawful basis** for the processing (e.g. performance of the delivery
  contract or legitimate interest), documented;
- a **DPIA**, or a documented decision that one is not required;
- an approved **retention policy**: how long parcel data may stay on the
  phone, and whether deletion should be automatic (today it is manual, per
  batch);
- a process for **data-subject requests** (access, rectification, erasure),
  noting that data exists only on individual phones and can be deleted only
  per batch;
- decisions on **encryption** and **iOS backups**, and a device check of
  ML Kit without network (§5–§6);
- device policy: screen lock, OS updates, what happens to a lost phone.
