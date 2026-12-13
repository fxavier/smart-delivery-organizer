# Glossary — Smart Delivery Organizer

- **Parcel** — one physical package; identified by its *tracking number* when the barcode was read.
- **Tracking number** — value decoded from the label barcode. Never assumed to contain address data. Unique when present.
- **Label** — the printed carrier sticker; read with OCR for recipient and address.
- **Draft (ParcelDraft)** — the editable fields the courier confirms before saving. Nothing is persisted before confirmation.
- **ScanDraft** — output of the scanning workflow (barcode + OCR extraction), input to the confirmation form.
- **Extraction** — deterministic, rule-based reading of OCR text into fields. Missing → null, never invented.
- **Requires review** — a parcel whose data was ambiguous or uncertain; stays visibly flagged.
- **Building** — a delivery location identified by the *building key*.
- **Building key** — normalised street | number | postal code | city [| entrance]. Null when incomplete → never auto-merged.
- **Bairro (neighbourhood)** — optional named area of a parcel (`Bairro Alto`). Top level of the groups screen.
- **Area** — a group of parcels: same bairro, or (no bairro known) same 4-digit postal zone and city, or *Sem bairro*. A building is never split across areas.
- **Street group** — buildings of one normalised street inside an area; "nearby addresses" means the same street.
- **Floor (canonical)** — `CAVE`, `CAVEn`, `RC`, `LOJA`, `SOBRELOJA`, `1`, `2`…; null = *Piso desconhecido*.
- **Apartment** — door on a floor (`ESQ`, `DTO`, `FRENTE`, `TRAS`, `A`…). Same floor, different apartments → same floor group.
- **Delivery batch** — a daily delivery session; when any batch exists exactly one is *active* (deleting it promotes the newest remaining).
- **Scan log** — audit row per scan attempt (success, duplicate, failure). No address data.
