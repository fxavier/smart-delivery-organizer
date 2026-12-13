import '../../../../core/utils/address_normalizer.dart';
import '../geo/street_positions.dart';
import '../../../parcels/domain/floor.dart';
import '../../../parcels/domain/parcel.dart';
import 'delivery_group.dart';

/// Groups a batch's parcels into Area (bairro) → Street → Building → Floor →
/// Parcel. Pure Dart.
class DeliveryGroupingService {
  const DeliveryGroupingService({this.positions = StreetPositions.empty});

  /// Offline street positions; streets found there are ordered by
  /// proximity inside each area. [StreetPositions.empty] keeps the
  /// alphabetical order.
  final StreetPositions positions;

  static const _n = AddressNormalizer();

  /// Area → Street → Building. A building is never split: its area comes
  /// from the first of its parcels (floor order) with a bairro. Without one,
  /// the bairro the [batch] gives for the same street, postal zone and city
  /// is used, but only when all of them agree; otherwise the 4-digit postal
  /// zone; otherwise 'Sem bairro'.
  ///
  /// [batch] is every parcel of the batch (defaults to [parcels]): pass it
  /// when [parcels] is filtered, so a search does not move parcels between
  /// areas.
  List<AreaGroup> groupByArea(List<Parcel> parcels, {List<Parcel>? batch}) {
    final buildings = group(parcels);
    // Street → bairro key → spellings seen.
    final streetBairros = <String, Map<String, Set<String>>>{};
    for (final p in batch ?? parcels) {
      final b = p.neighbourhood?.trim() ?? '';
      if (b.isEmpty) continue;
      streetBairros
          .putIfAbsent(_streetKey(p), () => {})
          .putIfAbsent(_bairroKey(b), () => {})
          .add(b);
    }
    String? inferred(Parcel p) {
      final found = streetBairros[_streetKey(p)];
      return found?.length == 1 ? _bestSpelling(found!.values.single) : null;
    }

    final areas = <String, _AreaDraft>{};
    for (final b in buildings) {
      final all = [for (final f in b.floors) ...f.parcels];
      final first = all.first;
      final bairro =
          all
              .map((p) => p.neighbourhood?.trim() ?? '')
              .where((s) => s.isNotEmpty)
              .firstOrNull ??
          inferred(first);
      final zone = _zone(first.postalCode);
      final city = first.city.trim();
      final (kind, key, label) = switch ((bairro, zone)) {
        (final String bairro, _) => (
          AreaKind.neighbourhood,
          'B|${_bairroKey(bairro)}|${_n.city(city)}',
          bairro,
        ),
        (null, final String zone) => (
          AreaKind.postalZone,
          'Z|$zone|${_n.city(city)}',
          'Zona postal $zone',
        ),
        (null, null) => (AreaKind.unknown, 'U', 'Sem bairro'),
      };
      final area = areas.putIfAbsent(
        key,
        () => _AreaDraft(key, kind, kind == AreaKind.unknown ? '' : city),
      );
      area.spellings.add(label);
      area.streets
          .putIfAbsent('${_n.street(first.street)}|${zone ?? ''}', () => [])
          .add(b);
    }

    final result = [
      for (final a in areas.values)
        AreaGroup(
          key: a.key,
          kind: a.kind,
          label: _bestSpelling(a.spellings),
          city: a.city,
          streets: _streets(a),
        ),
    ];
    return result..sort(
      (x, y) =>
          x.kind != y.kind
              ? x.kind.index.compareTo(y.kind.index)
              : _n.text(x.label) != _n.text(y.label)
              ? _n.text(x.label).compareTo(_n.text(y.label))
              : x.key.compareTo(y.key),
    );
  }

  /// Street cards of an area. Streets with a known position come first, in
  /// walking order: the northernmost, then always the nearest not yet
  /// visited. The rest follow by name, then postal zone (no zone last). A
  /// street name that appears in two zones of the area gets the zone in its
  /// label.
  List<StreetGroup> _streets(_AreaDraft a) {
    final streets = [
      for (final MapEntry(:key, :value) in a.streets.entries)
        _StreetDraft(
          key: key,
          name: key.substring(0, key.lastIndexOf('|')),
          zone: key.substring(key.lastIndexOf('|') + 1),
          buildings: value,
          // 'Sem bairro' streets are keyed without a city, so one card may
          // mix localities: no position rather than a wrong one.
          position:
              a.kind == AreaKind.unknown
                  ? null
                  : positions.locate(
                    value.first.floors.first.parcels.first.street,
                    value.first.floors.first.parcels.first.city,
                  ),
        ),
    ]..sort(_StreetDraft.byName);
    final perName = <String, int>{};
    for (final s in streets) {
      perName[s.name] = (perName[s.name] ?? 0) + 1;
    }
    return [
      for (final s in _walkingOrder(streets))
        StreetGroup(
          key: '${a.key}|${s.key}',
          label:
              perName[s.name]! > 1
                  ? '${_streetLabel(s.buildings.first)} · '
                      '${s.zone.isEmpty ? 'sem código postal' : s.zone}'
                  : _streetLabel(s.buildings.first),
          buildings: s.buildings, // already in door-number order
        ),
    ];
  }

  /// [byName] must already be sorted by name: it breaks every tie, so the
  /// order never depends on input order.
  // ponytail: nearest-neighbour is O(k²) per area and not an optimal route;
  // fine for the few dozen streets of one bairro.
  static List<_StreetDraft> _walkingOrder(List<_StreetDraft> byName) {
    final todo = [
      for (final s in byName)
        if (s.position != null) s,
    ];
    final route = <_StreetDraft>[];
    if (todo.isNotEmpty) {
      var current = todo.reduce(
        (a, b) => b.position!.lat > a.position!.lat ? b : a,
      );
      while (true) {
        route.add(current);
        todo.remove(current);
        if (todo.isEmpty) break;
        final from = current.position!;
        current = todo.reduce(
          (a, b) =>
              from.metresTo(b.position!) < from.metresTo(a.position!) ? b : a,
        );
      }
    }
    return [
      ...route,
      for (final s in byName)
        if (s.position == null) s,
    ];
  }

  /// 'Bairro Alto' over 'bº alto' / 'Alto'; ties broken alphabetically so
  /// the label never depends on input order.
  static String _bestSpelling(Iterable<String> spellings) =>
      (spellings.toList()..sort((a, b) {
            final pa = a.startsWith('Bairro ') ? 0 : 1;
            final pb = b.startsWith('Bairro ') ? 0 : 1;
            return pa != pb ? pa - pb : a.compareTo(b);
          }))
          .first;

  /// Street + postal zone + city: the same street name in another town or
  /// zone is a different street.
  static String _streetKey(Parcel p) =>
      '${_n.street(p.street)}|${_zone(p.postalCode)}|${_n.city(p.city)}';

  /// 'Bairro da Boavista', 'bº boavista' and 'Boavista' are the same bairro.
  static String _bairroKey(String bairro) => _n
      .text(bairro)
      .replaceFirst(RegExp(r'^(?:BAIRRO|B)\s+'), '')
      .replaceFirst(RegExp(r'^(?:DA|DE|DO|DAS|DOS)\s+'), '');

  /// First 4 digits of a valid PT postal code, else null.
  static String? _zone(String postalCode) =>
      _n.postalCode(postalCode)?.substring(0, 4);

  static String _streetLabel(BuildingGroup b) {
    final street = b.floors.first.parcels.first.street.trim();
    return street.isEmpty ? 'Sem rua' : street;
  }

  List<BuildingGroup> group(List<Parcel> parcels) {
    final byKey = <String, List<Parcel>>{};
    for (final p in parcels) {
      byKey.putIfAbsent(_groupKey(p), () => []).add(p);
    }
    final buildings = [
      for (final MapEntry(:key, :value) in byKey.entries)
        _building(key, value..sort(_compareParcels)),
    ];
    // Sort keys computed once per building, not per comparison.
    final order = {for (final b in buildings) b.key: _addressOrder(b)};
    return buildings..sort((a, b) => order[a.key]!.compareTo(order[b.key]!));
  }

  /// buildingId is trusted as-is (manual reassignment must win); parcels
  /// without one are never merged.
  static String _groupKey(Parcel p) => p.buildingId ?? 'parcel:${p.id}';

  /// [sorted] must already be in stable parcel order.
  static BuildingGroup _building(String key, List<Parcel> sorted) =>
      BuildingGroup(
        key: key,
        buildingId: sorted.first.buildingId,
        addressLabel: _addressLabel(sorted.first),
        floors: _floors(sorted),
      );

  static _AddressOrder _addressOrder(BuildingGroup b) {
    final p = b.floors.first.parcels.first;
    final number = _n.buildingNumber(p.buildingNumber);
    final m = number == null ? null : _numberParts.firstMatch(number);
    return _AddressOrder([
      _n.street(p.street),
      int.tryParse(m?[1] ?? '') ?? (1 << 30), // no number (s/n) → last
      m?[2] ?? '',
      _n.postalCode(p.postalCode) ?? _n.text(p.postalCode),
      _n.city(p.city),
      _n.entrance(p.entrance) ?? '',
      b.key, // final tie-break keeps the order total
    ]);
  }

  static String _addressLabel(Parcel p) {
    final entrance = p.entrance?.trim() ?? '';
    final door = switch (entrance) {
      '' => '',
      _ when _n.text(entrance).startsWith('ENTRADA') => ', $entrance',
      _ => ', Entrada $entrance',
    };
    final place = [
      p.street.trim(),
      p.buildingNumber.trim(),
    ].where((s) => s.isNotEmpty).join(', ');
    final area = [
      p.postalCode.trim(),
      p.city.trim(),
    ].where((s) => s.isNotEmpty).join(' ');
    return area.isEmpty ? '$place$door' : '$place$door — $area';
  }

  static List<FloorGroup> _floors(List<Parcel> sorted) {
    final byFloor = <String?, List<Parcel>>{};
    for (final p in sorted) {
      byFloor.putIfAbsent(p.floor, () => []).add(p);
    }
    return [
      for (final MapEntry(:key, :value) in byFloor.entries)
        FloorGroup(floor: key, label: floorLabel(key), parcels: value),
    ];
  }

  /// Total order: floor, apartment (natural, null last), recipient name
  /// (case/diacritic-insensitive), scannedAt, id.
  static int _compareParcels(Parcel a, Parcel b) {
    var c = _compareFloors(a.floor, b.floor);
    if (c != 0) return c;
    c = _compareNullableLast(a.apartment, b.apartment, _compareNatural);
    if (c != 0) return c;
    c = _n.text(a.recipientName).compareTo(_n.text(b.recipientName));
    if (c != 0) return c;
    c = a.scannedAt.compareTo(b.scannedAt);
    if (c != 0) return c;
    return a.id.compareTo(b.id);
  }

  static int _compareFloors(String? a, String? b) {
    final c = floorRank(a).compareTo(floorRank(b));
    if (c != 0) return c;
    // Same rank only for two unrecognised texts (or both null).
    return _compareNullableLast(a, b, (x, y) => x.compareTo(y));
  }

  static int _compareNullableLast<T>(T? a, T? b, int Function(T, T) cmp) {
    if (a == null) return b == null ? 0 : 1;
    if (b == null) return -1;
    return cmp(a, b);
  }

  static final _chunk = RegExp(r'\d+|\D+');
  static final _numberParts = RegExp(r'^(\d*)(.*)$');

  /// Natural order: digit runs compare numerically ('2' < '10').
  static int _compareNatural(String a, String b) {
    final ca = _chunk.allMatches(_n.text(a)).map((m) => m[0]!).toList();
    final cb = _chunk.allMatches(_n.text(b)).map((m) => m[0]!).toList();
    for (var i = 0; i < ca.length && i < cb.length; i++) {
      final na = int.tryParse(ca[i]);
      final nb = int.tryParse(cb[i]);
      final c =
          (na != null && nb != null)
              ? na.compareTo(nb)
              : ca[i].compareTo(cb[i]);
      if (c != 0) return c;
    }
    final c = ca.length.compareTo(cb.length);
    return c != 0 ? c : a.compareTo(b);
  }
}

/// Lexicographic tuple of Strings/ints.
class _AddressOrder implements Comparable<_AddressOrder> {
  const _AddressOrder(this.parts);

  final List<Comparable<Object>> parts;

  @override
  int compareTo(_AddressOrder other) {
    for (var i = 0; i < parts.length; i++) {
      final c = parts[i].compareTo(other.parts[i]);
      if (c != 0) return c;
    }
    return 0;
  }
}

class _AreaDraft {
  _AreaDraft(this.key, this.kind, this.city);
  final String key;
  final AreaKind kind;
  final String city;

  /// Every label the area's buildings gave; the best one is shown.
  final spellings = <String>{};

  /// Normalised street | postal zone → buildings, in door-number order.
  final streets = <String, List<BuildingGroup>>{};
}

class _StreetDraft {
  const _StreetDraft({
    required this.key,
    required this.name,
    required this.zone,
    required this.buildings,
    required this.position,
  });

  final String key;
  final String name;
  final String zone;
  final List<BuildingGroup> buildings;
  final GeoPoint? position;

  /// By normalised name, then postal zone (no zone last).
  static int byName(_StreetDraft x, _StreetDraft y) {
    final c = x.name.compareTo(y.name);
    if (c != 0) return c;
    if (x.zone.isEmpty != y.zone.isEmpty) return x.zone.isEmpty ? 1 : -1;
    return x.zone.compareTo(y.zone);
  }
}
