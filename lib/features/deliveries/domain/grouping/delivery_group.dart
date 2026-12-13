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

/// Buildings on one street of an area, in door-number order.
class StreetGroup extends Equatable {
  const StreetGroup({
    required this.key,
    required this.label,
    required this.buildings,
  });

  final String key;

  /// Street as printed on the first parcel ('Rua da Sofia').
  final String label;
  final List<BuildingGroup> buildings;

  int get parcelCount => buildings.fold(0, (n, b) => n + b.parcelCount);
  bool get hasReview => buildings.any((b) => b.hasReview);

  @override
  List<Object?> get props => [key, label, buildings];
}

/// How an [AreaGroup] was formed.
enum AreaKind {
  /// Same bairro (typed, read from the label, or known for the street).
  neighbourhood,

  /// No bairro known: same 4-digit postal code and city.
  postalZone,

  /// Neither bairro nor a valid postal code.
  unknown,
}

/// Top level: parcels of one bairro (or postal zone), street by street.
class AreaGroup extends Equatable {
  const AreaGroup({
    required this.key,
    required this.kind,
    required this.label,
    required this.city,
    required this.streets,
  });

  final String key;
  final AreaKind kind;

  /// 'Bairro Alto', 'Zona postal 1000' or 'Sem bairro'.
  final String label;
  final String city;
  final List<StreetGroup> streets;

  int get parcelCount => streets.fold(0, (n, s) => n + s.parcelCount);
  int get buildingCount => streets.fold(0, (n, s) => n + s.buildings.length);
  bool get hasReview => streets.any((s) => s.hasReview);

  @override
  List<Object?> get props => [key, kind, label, city, streets];
}
