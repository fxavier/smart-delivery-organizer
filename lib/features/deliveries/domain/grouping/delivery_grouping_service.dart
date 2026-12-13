import '../../../../core/utils/address_normalizer.dart';
import '../../../parcels/domain/floor.dart';
import '../../../parcels/domain/parcel.dart';
import 'delivery_group.dart';

/// Groups a batch's parcels into Area (bairro) → Street → Building → Floor →
/// Parcel. Pure Dart.
class DeliveryGroupingService {
  const DeliveryGroupingService();

  static const _n = AddressNormalizer();

  /// Area → Street → Building. A building is never split: its area comes
  /// from the first of its parcels with a bairro. Without one, the bairro
  /// another parcel in this batch gives for the same street (and postal
  /// zone) is used; otherwise the 4-digit postal zone; otherwise 'Sem
  /// bairro'.
  List<AreaGroup> groupByArea(List<Parcel> parcels) {
    final buildings = group(parcels);
    final streetBairro = <String, String>{};
    for (final p in parcels) {
      final b = p.neighbourhood?.trim() ?? '';
      if (b.isNotEmpty) streetBairro.putIfAbsent(_streetKey(p), () => b);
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
          streetBairro[_streetKey(first)];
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
        () =>
            _AreaDraft(key, kind, label, kind == AreaKind.unknown ? '' : city),
      );
      // Prefer the full spelling ('Bairro Alto') over 'bº alto' / 'Alto'.
      if (kind == AreaKind.neighbourhood &&
          !area.label.startsWith('Bairro ') &&
          label.startsWith('Bairro ')) {
        area.label = label;
      }
      area.streets.putIfAbsent(_n.street(first.street), () => []).add(b);
    }

    final result = [
      for (final a in areas.values)
        AreaGroup(
          key: a.key,
          kind: a.kind,
          label: a.label,
          city: a.city,
          streets: [
            for (final MapEntry(:key, :value) in a.streets.entries)
              StreetGroup(
                key: '${a.key}|$key',
                label: _streetLabel(value.first),
                buildings: value, // already in door-number order
              ),
          ]..sort((x, y) => _n.street(x.label).compareTo(_n.street(y.label))),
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

  /// Street + postal zone + city: the same street name in another town or
  /// zone is a different street.
  static String _streetKey(Parcel p) =>
      '${_n.street(p.street)}|${_zone(p.postalCode)}|${_n.city(p.city)}';

  /// 'Bairro Alto', 'bº alto' and 'Alto' are the same bairro.
  static String _bairroKey(String bairro) =>
      _n.text(bairro).replaceFirst(RegExp(r'^(?:BAIRRO|B)\s+'), '');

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
  _AreaDraft(this.key, this.kind, this.label, this.city);
  final String key;
  final AreaKind kind;
  String label;
  final String city;

  /// Normalised street → buildings, in insertion (door-number) order.
  final streets = <String, List<BuildingGroup>>{};
}
