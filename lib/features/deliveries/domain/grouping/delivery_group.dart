import 'package:equatable/equatable.dart';

import '../../../parcels/domain/parcel.dart';

class FloorGroup extends Equatable {
  const FloorGroup({
    required this.floor,
    required this.label,
    required this.parcels,
  });

  /// Canonical floor (see parcels/domain/floor.dart); null = unknown floor.
  final String? floor;
  final String label;
  final List<Parcel> parcels;

  @override
  List<Object?> get props => [floor, label, parcels];
}

class BuildingGroup extends Equatable {
  const BuildingGroup({
    required this.key,
    required this.buildingId,
    required this.addressLabel,
    required this.floors,
  });

  /// Stable id for UI state (expanded/collapsed). buildingId when matched,
  /// otherwise `parcel:{parcelId}` for an unmatched single parcel.
  final String key;

  /// Null when parcels could not be matched to a building safely.
  final String? buildingId;
  final String addressLabel;
  final List<FloorGroup> floors;

  int get parcelCount => floors.fold(0, (n, f) => n + f.parcels.length);
  bool get hasReview =>
      floors.any((f) => f.parcels.any((p) => p.requiresReview));

  @override
  List<Object?> get props => [key, buildingId, addressLabel, floors];
}
