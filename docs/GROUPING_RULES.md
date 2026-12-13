# Grouping rules

`DeliveryGroupingService.groupByArea(List<Parcel>)`
(`lib/features/deliveries/domain/grouping/delivery_grouping_service.dart`)
turns the active batch's parcels into **Area (bairro) → Street → Building →
Floor → Parcel**. It builds on `group(List<Parcel>)`, which produces the
Building → Floor → Parcel part. Both are pure Dart with no I/O.
`DeliveryGroupsCubit` calls `groupByArea` every time the batch's parcels, the
search text or the status filter change.

Output types (`delivery_group.dart`):

- `AreaGroup`: `key`, `kind` (`neighbourhood`, `postalZone`, `unknown`),
  `label`, `city`, `streets`, plus `parcelCount`, `buildingCount` and
  `hasReview`.
- `StreetGroup`: `key`, `label` (street as printed), `buildings` (in
  door-number order), plus `parcelCount` and `hasReview`.

- `BuildingGroup`: `key`, `buildingId` (null when unmatched),
  `addressLabel`, `floors`, plus `parcelCount` and `hasReview` (true if any
  parcel requires review).
- `FloorGroup`: `floor` (canonical or null), `label`, `parcels`.

## 0. Areas and streets

A building is never split: its area is decided once, from its parcels.

1. **Bairro.** The first non-blank `neighbourhood` among the building's
   parcels, in floor order (typed by the courier or read from the label). If
   a building's parcels name different bairros, the first one wins and no
   review flag is raised: the courier sees the building under that bairro.
2. **Bairro known for the street.** Otherwise, the bairro that the batch
   gives for the same street, 4-digit postal zone and city, **only when every
   parcel there that names a bairro names the same one**. Conflicting
   bairros on a street infer nothing. Inference uses the whole batch, not
   just the parcels left after search or status filtering, so filtering
   never moves a parcel to another area. "Nearby addresses" means the same
   street: no map or GPS is used.
3. **Postal zone.** Otherwise, the first 4 digits of a valid postal code plus
   the city: label `Zona postal 1100`.
4. **Sem bairro.** No bairro and no valid postal code.

Bairro matching ignores case, accents, a leading `Bairro` / `Bº` and a
leading `da`/`de`/`do`/`das`/`dos`: `Bairro da Boavista`, `bº boavista` and
`Boavista` are the same area. The label is the spelling that starts with
`Bairro `, ties broken alphabetically, so it never depends on input order.
The same bairro name in another city is another area.

Within an area, buildings are grouped by normalised street (`Rua da Sofia` =
`R. Sofia`) and postal zone. A street that appears in two zones of one area
gets two cards, labelled with the zone (`Rua da Sofia · 1100`). Order: areas
by kind (bairros, then postal zones, then `Sem bairro`), then by label;
streets in walking order (below); buildings by door number (section 4).

**Walking order of streets.** `DeliveryGroupingService(positions:)` takes
offline street positions (`StreetPositions`, Coimbra district, from
OpenStreetMap). A street is located by its name and the label's locality: the
locality is mapped to its municipality (`Souselas` → Coimbra), then the
street is looked up there. Streets with a position come first: the
northernmost, then always the nearest one not yet visited (straight-line
distance; not road distance and not an optimal route). Streets without a
position follow, by normalised name then zone. Ties are broken by name, so
the order never depends on input order. Without positions
(`StreetPositions.empty`) the order is alphabetical.

Data: `assets/geo/coimbra_streets.tsv` (municipality, street, lat, lon; only
streets whose name, across all named ways including tracks and footpaths, is
one cluster no wider than 2 km in its municipality) and
`assets/geo/coimbra_places.tsv` (locality → municipality, from municipality,
parish and place names; a name used, at the same or a higher rank, outside
the district or in two municipalities, after normalisation, is left out).
Known gap: a few kept names (Lousã, Penacova, Tábua, Pomares, Bom Sucesso)
also exist outside the district at a lower rank, so a label from, say, Lousa
(Castelo Branco) would be looked up in Lousã. The app treats two
localities that normalise alike in different municipalities as unknown.
Streets of the `Sem bairro` area are never located: that area has no city in
its key, so one street card may mix localities. Both are built by `tool/geo/build_coimbra_streets.py` from the
Geofabrik Portugal extract. Data © OpenStreetMap contributors, ODbL.

## 1. Which parcels share a building

- The group key is the parcel's **`buildingId`, trusted as stored**. The
  service does not compare addresses itself. Building identity is decided when
  the parcel is saved (see [DOMAIN_MODEL](DOMAIN_MODEL.md#building-identity)),
  and a **manual reassignment** from the parcel details screen always wins.
- A parcel **without `buildingId`** (incomplete or invalid address) is never
  merged. It forms its own group with key `parcel:{parcelId}`. The groups
  screen marks it "· sem prédio".
- `BuildingGroup.key` is stable, so the UI uses it for expanded/collapsed
  state.

## 2. Floors within a building

- Parcels are grouped by their canonical `floor` value. Parcels with
  different apartments on the same floor share one floor group.
- Floor groups follow `floorRank`: `CAVEn` (deepest first) → `CAVE` → `RC` →
  `LOJA` → `SOBRELOJA` → `1`, `2`, … → unrecognised floor text (alphabetical)
  → **unknown floor (null) last, labelled "Piso desconhecido"**.
- Labels come from `floorLabel`: `2.ª Cave`, `Cave`, `R/C`, `Loja`,
  `Sobreloja`, `3.º Andar`; unrecognised text is shown as stored.

## 3. Parcel order within a floor

Total order, so the output never depends on input order:

1. floor (as above);
2. apartment, **natural order** (`2` < `10`, digit runs compared
   numerically; case and diacritics ignored), parcels without an apartment
   last;
3. recipient name, case- and diacritic-insensitive;
4. `scannedAt`;
5. parcel `id`.

## 4. Building order

Buildings are sorted by a tuple computed once per building from its first
(sorted) parcel:

1. normalised street (`AddressNormalizer.street`: street type expanded,
   particles dropped, no diacritics);
2. door number, numerically (`8` < `10`). A building without a number
   (`s/n`) sorts last within its street;
3. the door number's suffix (`10` < `10A` < `10B`);
4. postal code;
5. city;
6. entrance (none first);
7. the group key, as the final tie-break.

This is an address order, not a route. The app does not optimise routes.

## 5. Address label

`addressLabel` is built from the first parcel of the group:

```
{street}, {number}[, Entrada X] — {postal code} {city}
```

- Blank parts are omitted, along with their separators. No stray commas or
  dashes are produced.
- An entrance that already starts with "Entrada" is shown as is. Any other
  entrance gets the prefix "Entrada " (e.g. `B` → `, Entrada B`).

## 6. Filtering (groups screen)

`DeliveryGroupsCubit` filters before grouping:

- search text, case- and diacritic-insensitive, matched against recipient
  name, tracking number, street and bairro;
- optional status filter (one `ParcelStatus`).

Groups therefore contain only matching parcels. The unfiltered total is used
to choose the empty-state message: "Ainda não há encomendas neste lote." when
the batch is empty, "Nenhuma encomenda corresponde à pesquisa." when nothing
matches the filter.

## 7. Complexity and tests

- Bucketing is O(n). Sorting the parcels in each building and sorting the
  buildings (with precomputed keys) is O(n log n) overall.
- `test/features/deliveries/domain/grouping/delivery_grouping_service_test.dart`
  covers the rules above. That includes input-order independence (shuffled
  input gives identical output), review flags, and a **600-parcel** batch.
  The 600-parcel test checks that every parcel appears exactly once, in the
  right building and floor. It also checks that grouping finishes in under 2 s.
  That bound is deliberately generous: it guards against O(n²) behaviour, not
  against slow CI.
