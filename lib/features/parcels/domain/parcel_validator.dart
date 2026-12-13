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

  static const _requiredMessages = {
    ParcelField.recipientName: 'Indique o destinatário.',
    ParcelField.street: 'Indique a rua.',
    ParcelField.buildingNumber: 'Indique o número da porta.',
    ParcelField.postalCode: 'Indique o código postal.',
    ParcelField.city: 'Indique a localidade.',
  };

  ParcelValidation validate(ParcelDraft draft) {
    final required = {
      ParcelField.recipientName: draft.recipientName,
      ParcelField.street: draft.street,
      ParcelField.buildingNumber: draft.buildingNumber,
      ParcelField.postalCode: draft.postalCode,
      ParcelField.city: draft.city,
    };
    final errors = <ParcelField, String>{
      for (final e in required.entries)
        if (e.value.trim().isEmpty) e.key: _requiredMessages[e.key]!,
    };
    if (!errors.containsKey(ParcelField.postalCode) &&
        _normalizer.postalCode(draft.postalCode) == null) {
      errors[ParcelField.postalCode] =
          'Código postal inválido (formato 0000-000).';
    }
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
