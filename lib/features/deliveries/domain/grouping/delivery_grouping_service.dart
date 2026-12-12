import '../../../../core/utils/address_normalizer.dart';
import '../../../parcels/domain/floor.dart';
import '../../../parcels/domain/parcel.dart';
import 'delivery_group.dart';

/// Groups a batch's parcels into Building → Floor → Parcel. Pure Dart.
class DeliveryGroupingService {
  const DeliveryGroupingService();

  static const _n = AddressNormalizer();

  List<BuildingGroup> group(List<Parcel> parcels) {
    final byKey = <String, List<Parcel>>{};
    for (final p in parcels) {
      byKey.putIfAbsent(_buildingKey(p), () => []).add(p);
    }
    return [
      for (final MapEntry(:key, :value) in byKey.entries)
        _building(key, value..sort(_compareParcels)),
    ];
  }

  /// buildingId is trusted as-is (manual reassignment must win); parcels
  /// without one are never merged.
  static String _buildingKey(Parcel p) => p.buildingId ?? 'parcel:${p.id}';

  /// [sorted] must already be in stable parcel order.
  static BuildingGroup _building(String key, List<Parcel> sorted) =>
      BuildingGroup(
        key: key,
        buildingId: sorted.first.buildingId,
        addressLabel: _addressLabel(sorted.first),
        floors: _floors(sorted),
      );

  static String _addressLabel(Parcel p) {
    final entrance = p.entrance?.trim() ?? '';
    final door = switch (entrance) {
      '' => '',
      _ when _n.text(entrance).startsWith('ENTRADA') => ', $entrance',
      _ => ', Entrada $entrance',
    };
    return '${p.street.trim()}, ${p.buildingNumber.trim()}$door'
        ' — ${p.postalCode.trim()} ${p.city.trim()}';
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
