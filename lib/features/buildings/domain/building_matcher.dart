import '../../../core/utils/address_normalizer.dart';

/// Deterministic building identity from address parts. Pure Dart.
class BuildingMatcher {
  const BuildingMatcher([this._n = const AddressNormalizer()]);

  final AddressNormalizer _n;

  /// Normalised key, or null when the address is incomplete or invalid —
  /// such parcels are never merged automatically.
  String? keyFor({
    required String street,
    required String buildingNumber,
    required String postalCode,
    required String city,
    String? entrance,
  }) {
    final s = _n.street(street);
    final b = _n.buildingNumber(buildingNumber);
    final p = _n.postalCode(postalCode);
    final c = _n.city(city);
    if (s.isEmpty || b == null || p == null || c.isEmpty) return null;
    final e = _n.entrance(entrance);
    return [s, b, p, c, if (e != null) e].join('|');
  }
}
