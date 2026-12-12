import 'package:equatable/equatable.dart';

class Building extends Equatable {
  const Building({
    required this.id,
    required this.street,
    required this.buildingNumber,
    required this.postalCode,
    required this.city,
    this.entrance,
    required this.normalizedKey,
  });

  final String id;
  final String street;
  final String buildingNumber;
  final String postalCode;
  final String city;
  final String? entrance;

  /// Deterministic identity, see `BuildingMatcher.keyFor`.
  final String normalizedKey;

  @override
  List<Object?> get props => [
    id,
    street,
    buildingNumber,
    postalCode,
    city,
    entrance,
    normalizedKey,
  ];
}
