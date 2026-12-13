import 'package:equatable/equatable.dart';

enum ExtractionField {
  recipientName,
  street,
  buildingNumber,
  postalCode,
  city,
  floor,
  apartment,
  entrance,
  neighbourhood,
}

enum WarningKind { missing, ambiguous, invalid, lowConfidence }

class ExtractionWarning extends Equatable {
  const ExtractionWarning(this.field, this.kind, this.message);
  final ExtractionField? field;
  final WarningKind kind;

  /// pt-PT message shown on the confirmation form.
  final String message;

  @override
  List<Object?> get props => [field, kind, message];
}

/// Best-effort fields read from a label. Null means "not found" — extractors
/// never invent values. [rawText] keeps the original OCR text.
class ExtractedParcelData extends Equatable {
  const ExtractedParcelData({
    this.recipientName,
    this.street,
    this.buildingNumber,
    this.postalCode,
    this.city,
    this.floor,
    this.apartment,
    this.entrance,
    this.neighbourhood,
    this.warnings = const [],
    required this.rawText,
  });

  final String? recipientName;
  final String? street;
  final String? buildingNumber;
  final String? postalCode;
  final String? city;
  final String? floor;
  final String? apartment;
  final String? entrance;
  final String? neighbourhood;
  final List<ExtractionWarning> warnings;
  final String rawText;

  bool get requiresReview => warnings.isNotEmpty;

  @override
  List<Object?> get props => [
    recipientName,
    street,
    buildingNumber,
    postalCode,
    city,
    floor,
    apartment,
    entrance,
    neighbourhood,
    warnings,
    rawText,
  ];
}
