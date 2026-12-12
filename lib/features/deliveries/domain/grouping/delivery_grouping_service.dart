import '../../../parcels/domain/parcel.dart';
import 'delivery_group.dart';

/// Groups a batch's parcels into Building → Floor → Parcel. Pure Dart.
class DeliveryGroupingService {
  const DeliveryGroupingService();

  List<BuildingGroup> group(List<Parcel> parcels) =>
      throw UnimplementedError('slice S-B');
}
