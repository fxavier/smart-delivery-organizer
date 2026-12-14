import 'package:equatable/equatable.dart';

import '../../../core/utils/address_normalizer.dart';
import 'parcel.dart';

/// Editable fields of a [ParcelDraft], used to attach messages to inputs.
enum ParcelField {
  trackingNumber,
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

/// Outcome of [ParcelValidator.validate]. [errors] block saving;
/// [warnings] are shown but never block. One message per field (pt-PT).
class ParcelValidation extends Equatable {
  const ParcelValidation({this.errors = const {}, this.warnings = const {}});

  final Map<ParcelField, String> errors;
  final Map<ParcelField, String> warnings;

  bool get isValid => errors.isEmpty;

  @override
  List<Object?> get props => [errors, warnings];
}

/// Pure check of a draft before it is persisted.
class ParcelValidator {
  const ParcelValidator([this._normalizer = const AddressNormalizer()]);

  final AddressNormalizer _normalizer;

  /// No field is required; only a filled-in postal code must be well-formed.
  ParcelValidation validate(ParcelDraft draft) {
    final errors = <ParcelField, String>{
      if (!_isBlank(draft.postalCode) &&
          _normalizer.postalCode(draft.postalCode) == null)
        ParcelField.postalCode: 'Código postal inválido (formato 0000-000).',
    };
    final warnings = <ParcelField, String>{
      if (_isBlank(draft.trackingNumber))
        ParcelField.trackingNumber: 'Sem número de seguimento.',
      if (_isBlank(draft.floor)) ParcelField.floor: 'Piso desconhecido.',
    };
    return ParcelValidation(errors: errors, warnings: warnings);
  }

  static bool _isBlank(String? v) => v == null || v.trim().isEmpty;
}

extension ParcelDraftFields on ParcelDraft {
  /// The value of [field] in this draft (null/blank when absent).
  String? valueOf(ParcelField field) => switch (field) {
    ParcelField.trackingNumber => trackingNumber,
    ParcelField.recipientName => recipientName,
    ParcelField.street => street,
    ParcelField.buildingNumber => buildingNumber,
    ParcelField.postalCode => postalCode,
    ParcelField.city => city,
    ParcelField.floor => floor,
    ParcelField.apartment => apartment,
    ParcelField.entrance => entrance,
    ParcelField.neighbourhood => neighbourhood,
  };
}
