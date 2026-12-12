import '../../../parcels/domain/floor.dart';
import '../../../parcels/domain/parcel.dart';
import 'delivery_group.dart';

/// Groups a batch's parcels into Building → Floor → Parcel. Pure Dart.
class DeliveryGroupingService {
  const DeliveryGroupingService();

  List<BuildingGroup> group(List<Parcel> parcels) {
    final byKey = <String, List<Parcel>>{};
    for (final p in parcels) {
      byKey.putIfAbsent(_buildingKey(p), () => []).add(p);
    }
    return [
      for (final MapEntry(:key, :value) in byKey.entries)
        BuildingGroup(
          key: key,
          buildingId: value.first.buildingId,
          addressLabel: '',
          floors: _floors(value),
        ),
    ];
  }

  /// buildingId is trusted as-is (manual reassignment must win); parcels
  /// without one are never merged.
  static String _buildingKey(Parcel p) => p.buildingId ?? 'parcel:${p.id}';

  static List<FloorGroup> _floors(List<Parcel> parcels) {
    final byFloor = <String?, List<Parcel>>{};
    for (final p in parcels) {
      byFloor.putIfAbsent(p.floor, () => []).add(p);
    }
    return [
      for (final MapEntry(:key, :value) in byFloor.entries)
        FloorGroup(floor: key, label: floorLabel(key), parcels: value),
    ];
  }
}
