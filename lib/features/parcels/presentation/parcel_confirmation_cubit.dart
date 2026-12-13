import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/address_normalizer.dart';
import '../../deliveries/domain/delivery_batch_repository.dart';
import '../../scanning/domain/extraction/extracted_parcel_data.dart';
import '../../scanning/domain/extraction/floor_extractor.dart';
import '../../scanning/domain/scan_draft.dart';
import '../domain/parcel.dart';
import '../domain/parcel_repository.dart';
import '../domain/parcel_validator.dart';

enum ConfirmationStatus { editing, saving, saved, failure }

class ParcelConfirmationState extends Equatable {
  const ParcelConfirmationState({
    required this.draft,
    required this.validation,
    this.status = ConfirmationStatus.editing,
    this.showErrors = false,
    this.fieldWarnings = const {},
    this.generalWarnings = const [],
    this.rawText,
    this.isEdit = false,
    this.failure,
    this.saved,
  });

  final ParcelDraft draft;
  final ParcelValidation validation;
  final ConfirmationStatus status;

  /// Blocking errors are shown only after the first save attempt.
  final bool showErrors;

  /// Extraction warnings attached to a field.
  final Map<ParcelField, String> fieldWarnings;

  /// Extraction warnings not tied to a field (shown in the top banner).
  final List<String> generalWarnings;

  /// Original OCR text, when the label was read.
  final String? rawText;

  /// True when editing an existing parcel instead of confirming a scan.
  final bool isEdit;
  final AppException? failure;
  final Parcel? saved;

  bool get hasExtractionWarnings =>
      fieldWarnings.isNotEmpty || generalWarnings.isNotEmpty;

  ParcelConfirmationState copyWith({
    ParcelDraft? draft,
    ParcelValidation? validation,
    ConfirmationStatus? status,
    bool? showErrors,
    Map<ParcelField, String>? fieldWarnings,
    AppException? failure,
    Parcel? saved,
  }) => ParcelConfirmationState(
    draft: draft ?? this.draft,
    validation: validation ?? this.validation,
    status: status ?? this.status,
    showErrors: showErrors ?? this.showErrors,
    fieldWarnings: fieldWarnings ?? this.fieldWarnings,
    generalWarnings: generalWarnings,
    rawText: rawText,
    isEdit: isEdit,
    failure: failure,
    saved: saved,
  );

  @override
  List<Object?> get props => [
    draft,
    validation,
    status,
    showErrors,
    fieldWarnings,
    generalWarnings,
    rawText,
    isEdit,
    failure,
    saved,
  ];
}

/// Confirms a scanned parcel (create) or edits an existing one (edit).
/// Nothing is persisted until [save] succeeds.
class ParcelConfirmationCubit extends Cubit<ParcelConfirmationState> {
  ParcelConfirmationCubit.create({
    required ScanDraft scan,
    required ParcelRepository parcels,
    required DeliveryBatchRepository batches,
    ParcelValidator validator = const ParcelValidator(),
  }) : _parcels = parcels,
       _batches = batches,
       _validator = validator,
       _parcelId = null,
       super(_initialFromScan(scan, validator));

  ParcelConfirmationCubit.edit({
    required Parcel parcel,
    required ParcelRepository parcels,
    ParcelValidator validator = const ParcelValidator(),
  }) : _parcels = parcels,
       _batches = null,
       _validator = validator,
       _parcelId = parcel.id,
       super(
         ParcelConfirmationState(
           draft: parcel.toDraft(),
           validation: validator.validate(parcel.toDraft()),
           isEdit: true,
         ),
       );

  final ParcelRepository _parcels;
  final DeliveryBatchRepository? _batches;
  final ParcelValidator _validator;
  final String? _parcelId;

  static ParcelConfirmationState _initialFromScan(
    ScanDraft scan,
    ParcelValidator validator,
  ) {
    final e = scan.extracted;
    final draft = ParcelDraft(
      trackingNumber: scan.trackingNumber,
      barcodeFormat: scan.barcodeFormat,
      recipientName: e?.recipientName ?? '',
      street: e?.street ?? '',
      buildingNumber: e?.buildingNumber ?? '',
      postalCode: e?.postalCode ?? '',
      city: e?.city ?? '',
      floor: e?.floor,
      apartment: e?.apartment,
      entrance: e?.entrance,
      neighbourhood: e?.neighbourhood,
      requiresReview: e?.requiresReview ?? false,
    );
    final warnings = e?.warnings ?? const [];
    return ParcelConfirmationState(
      draft: draft,
      validation: validator.validate(draft),
      fieldWarnings: {
        for (final w in warnings)
          if (w.field case final f?) _toParcelField(f): w.message,
      },
      generalWarnings: [
        for (final w in warnings)
          if (w.field == null) w.message,
      ],
      rawText: e?.rawText,
    );
  }

  static const _normalizer = AddressNormalizer();

  /// Floor as typed ('R/C', '2 Esq') → canonical form (see floor.dart), so
  /// grouping orders it correctly. An apartment found in the floor text is
  /// kept beside a typed one, never dropped.
  // ponytail: raw-token check, so 'ESQUERDO' + 'ESQ' saves both; map side
  // words first if couriers complain.
  static ParcelDraft _withCanonicalFloor(ParcelDraft d) {
    final info = const FloorExtractor().canonicalise(d.floor ?? '');
    final typed = _normalizer.text(d.apartment ?? '');
    final found = info.apartment;
    // Typed apartment wins; an apartment read from the floor field that the
    // typed one does not already mention is kept beside it, never dropped.
    final apartment =
        typed.isEmpty
            ? found
            : (found == null || typed.split(' ').contains(found))
            ? typed
            : '$typed $found';
    return d.withFloor(floor: info.floor, apartment: apartment);
  }

  static ParcelField _toParcelField(ExtractionField f) => switch (f) {
    ExtractionField.recipientName => ParcelField.recipientName,
    ExtractionField.street => ParcelField.street,
    ExtractionField.buildingNumber => ParcelField.buildingNumber,
    ExtractionField.postalCode => ParcelField.postalCode,
    ExtractionField.city => ParcelField.city,
    ExtractionField.floor => ParcelField.floor,
    ExtractionField.apartment => ParcelField.apartment,
    ExtractionField.entrance => ParcelField.entrance,
    ExtractionField.neighbourhood => ParcelField.neighbourhood,
  };

  void changed(ParcelDraft draft) {
    if (state.status == ConfirmationStatus.saving) return;
    emit(
      state.copyWith(
        draft: draft,
        validation: _validator.validate(draft),
        status: ConfirmationStatus.editing,
        // An extraction warning no longer applies once the courier edits
        // that field.
        fieldWarnings: {
          for (final e in state.fieldWarnings.entries)
            if (draft.valueOf(e.key) == state.draft.valueOf(e.key))
              e.key: e.value,
        },
      ),
    );
  }

  Future<void> save() async {
    if (state.status == ConfirmationStatus.saving) return;
    final validation = _validator.validate(state.draft);
    if (!validation.isValid) {
      emit(
        state.copyWith(
          validation: validation,
          showErrors: true,
          status: ConfirmationStatus.editing,
        ),
      );
      return;
    }
    emit(state.copyWith(status: ConfirmationStatus.saving, showErrors: true));
    ParcelConfirmationState next;
    try {
      final Parcel saved;
      final draft = _withCanonicalFloor(state.draft);
      if (_parcelId case final id?) {
        saved = await _parcels.updateDetails(id, draft);
      } else {
        final batch = await _batches!.watchActive().first;
        if (batch == null) throw const NoActiveBatchException();
        saved = await _parcels.create(draft, batchId: batch.id);
      }
      next = state.copyWith(status: ConfirmationStatus.saved, saved: saved);
    } on AppException catch (e) {
      next = state.copyWith(status: ConfirmationStatus.failure, failure: e);
    } catch (e) {
      next = state.copyWith(
        status: ConfirmationStatus.failure,
        // Type only: messages may carry parcel data.
        failure: DatabaseException(e.runtimeType.toString()),
      );
    }
    // A confirmed save always completes; only the UI update is skipped.
    if (!isClosed) emit(next);
  }
}
