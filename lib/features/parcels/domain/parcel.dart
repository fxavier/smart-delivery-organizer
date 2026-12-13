import 'package:equatable/equatable.dart';

enum ParcelStatus { pending, outForDelivery, delivered, failed, returned }

/// The fields a courier confirms or corrects before a parcel is saved.
///
/// Address fields hold what the courier sees (display form); normalisation
/// happens only when computing building keys.
/// [floor] uses the canonical form documented in `floor.dart`.
class ParcelDraft extends Equatable {
  const ParcelDraft({
    this.trackingNumber,
    this.barcodeFormat,
    required this.recipientName,
    required this.street,
    required this.buildingNumber,
    required this.postalCode,
    required this.city,
    this.floor,
    this.apartment,
    this.entrance,
    this.neighbourhood,
    this.requiresReview = false,
  });

  final String? trackingNumber;
  final String? barcodeFormat;
  final String recipientName;
  final String street;
  final String buildingNumber;
  final String postalCode;
  final String city;
  final String? floor;
  final String? apartment;
  final String? entrance;

  /// Bairro / urbanização, when known. Groups nearby streets together.
  final String? neighbourhood;
  final bool requiresReview;

  /// Same draft with another floor and apartment (both may become null).
  ParcelDraft withFloor({required String? floor, required String? apartment}) =>
      ParcelDraft(
        trackingNumber: trackingNumber,
        barcodeFormat: barcodeFormat,
        recipientName: recipientName,
        street: street,
        buildingNumber: buildingNumber,
        postalCode: postalCode,
        city: city,
        floor: floor,
        apartment: apartment,
        entrance: entrance,
        neighbourhood: neighbourhood,
        requiresReview: requiresReview,
      );

  @override
  List<Object?> get props => [
    trackingNumber,
    barcodeFormat,
    recipientName,
    street,
    buildingNumber,
    postalCode,
    city,
    floor,
    apartment,
    entrance,
    neighbourhood,
    requiresReview,
  ];
}

class Parcel extends Equatable {
  const Parcel({
    required this.id,
    this.trackingNumber,
    this.barcodeFormat,
    required this.recipientName,
    required this.street,
    required this.buildingNumber,
    required this.postalCode,
    required this.city,
    this.floor,
    this.apartment,
    this.entrance,
    this.neighbourhood,
    required this.status,
    required this.scannedAt,
    required this.requiresReview,
    required this.batchId,
    this.buildingId,
  });

  final String id;
  final String? trackingNumber;
  final String? barcodeFormat;
  final String recipientName;
  final String street;
  final String buildingNumber;
  final String postalCode;
  final String city;
  final String? floor;
  final String? apartment;
  final String? entrance;

  /// Bairro / urbanização, when known. Groups nearby streets together.
  final String? neighbourhood;
  final ParcelStatus status;
  final DateTime scannedAt;
  final bool requiresReview;
  final String batchId;

  /// Null when the address is too incomplete to match a building safely.
  final String? buildingId;

  ParcelDraft toDraft() => ParcelDraft(
    trackingNumber: trackingNumber,
    barcodeFormat: barcodeFormat,
    recipientName: recipientName,
    street: street,
    buildingNumber: buildingNumber,
    postalCode: postalCode,
    city: city,
    floor: floor,
    apartment: apartment,
    entrance: entrance,
    neighbourhood: neighbourhood,
    requiresReview: requiresReview,
  );

  Parcel copyWith({ParcelStatus? status, String? buildingId}) => Parcel(
    id: id,
    trackingNumber: trackingNumber,
    barcodeFormat: barcodeFormat,
    recipientName: recipientName,
    street: street,
    buildingNumber: buildingNumber,
    postalCode: postalCode,
    city: city,
    floor: floor,
    apartment: apartment,
    entrance: entrance,
    neighbourhood: neighbourhood,
    status: status ?? this.status,
    scannedAt: scannedAt,
    requiresReview: requiresReview,
    batchId: batchId,
    buildingId: buildingId ?? this.buildingId,
  );

  @override
  List<Object?> get props => [
    id,
    trackingNumber,
    barcodeFormat,
    recipientName,
    street,
    buildingNumber,
    postalCode,
    city,
    floor,
    apartment,
    entrance,
    neighbourhood,
    status,
    scannedAt,
    requiresReview,
    batchId,
    buildingId,
  ];
}
