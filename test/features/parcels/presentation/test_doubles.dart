import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/features/buildings/domain/building_repository.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/delivery_batch.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/delivery_batch_repository.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/grouping/delivery_grouping_service.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel_repository.dart';

/// Shared mocks and fixtures for presentation tests.
class MockParcelRepository extends Mock implements ParcelRepository {}

class MockDeliveryBatchRepository extends Mock
    implements DeliveryBatchRepository {}

class MockBuildingRepository extends Mock implements BuildingRepository {}

class MockDeliveryGroupingService extends Mock
    implements DeliveryGroupingService {}

final batch = DeliveryBatch(
  id: 'b1',
  name: 'Entregas 12/12/2026',
  deliveryDate: DateTime(2026, 12, 12),
  createdAt: DateTime(2026, 12, 12, 8),
);

const validDraft = ParcelDraft(
  trackingNumber: 'PT123',
  recipientName: 'Ana Silva',
  street: 'Rua da Sofia',
  buildingNumber: '10',
  postalCode: '3000-123',
  city: 'Coimbra',
  floor: '2',
  apartment: 'ESQ',
);

Parcel parcel(
  String id, {
  String? buildingId = 'bd1',
  ParcelStatus status = ParcelStatus.pending,
  bool requiresReview = false,
  String recipientName = 'Ana Silva',
  String? trackingNumber,
  String? floor = '2',
  String? neighbourhood,
}) => Parcel(
  id: id,
  trackingNumber: trackingNumber ?? 'TN-$id',
  recipientName: recipientName,
  street: 'Rua da Sofia',
  buildingNumber: '10',
  postalCode: '3000-123',
  city: 'Coimbra',
  floor: floor,
  apartment: 'ESQ',
  neighbourhood: neighbourhood,
  status: status,
  scannedAt: DateTime(2026, 12, 12, 9),
  requiresReview: requiresReview,
  batchId: 'b1',
  buildingId: buildingId,
);

void registerFallbacks() {
  registerFallbackValue(validDraft);
  registerFallbackValue(ParcelStatus.pending);
  registerFallbackValue(<Parcel>[]);
  registerFallbackValue(DateTime(2026));
}
