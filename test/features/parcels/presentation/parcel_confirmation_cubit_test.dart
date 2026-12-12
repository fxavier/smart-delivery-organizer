import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/delivery_batch.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel_validator.dart';
import 'package:smart_delivery_organizer/features/parcels/presentation/parcel_confirmation_cubit.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/extraction/extracted_parcel_data.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/scan_draft.dart';

import 'test_doubles.dart';

void main() {
  late MockParcelRepository parcels;
  late MockDeliveryBatchRepository batches;

  setUpAll(registerFallbacks);

  setUp(() {
    parcels = MockParcelRepository();
    batches = MockDeliveryBatchRepository();
    when(() => batches.watchActive()).thenAnswer((_) => Stream.value(batch));
  });

  const scan = ScanDraft(
    trackingNumber: 'PT123',
    extracted: ExtractedParcelData(
      recipientName: 'Ana Silva',
      street: 'Rua da Sofia',
      buildingNumber: '10',
      postalCode: '3000-123',
      city: 'Coimbra',
      floor: '2',
      apartment: 'ESQ',
      warnings: [
        ExtractionWarning(
          ExtractionField.floor,
          WarningKind.ambiguous,
          'Piso ambíguo.',
        ),
        ExtractionWarning(null, WarningKind.lowConfidence, 'Leitura fraca.'),
      ],
      rawText: 'ANA SILVA\nRUA DA SOFIA 10',
    ),
  );

  ParcelConfirmationCubit build() => ParcelConfirmationCubit.create(
    scan: scan,
    parcels: parcels,
    batches: batches,
  );

  test('starts editing with the extracted draft and its warnings', () {
    final cubit = build();
    expect(cubit.state.status, ConfirmationStatus.editing);
    expect(cubit.state.draft, validDraft.copyWithReview(true));
    expect(cubit.state.fieldWarnings, {ParcelField.floor: 'Piso ambíguo.'});
    expect(cubit.state.generalWarnings, ['Leitura fraca.']);
    expect(cubit.state.rawText, 'ANA SILVA\nRUA DA SOFIA 10');
    expect(cubit.state.isEdit, isFalse);
  });

  final saved = parcel('p1');

  blocTest<ParcelConfirmationCubit, ParcelConfirmationState>(
    'saves a valid draft into the active batch',
    setUp: () {
      when(
        () => parcels.create(any(), batchId: any(named: 'batchId')),
      ).thenAnswer((_) async => saved);
    },
    build: build,
    act: (c) => c.save(),
    expect:
        () => [
          isA<ParcelConfirmationState>().having(
            (s) => s.status,
            'status',
            ConfirmationStatus.saving,
          ),
          isA<ParcelConfirmationState>()
              .having((s) => s.status, 'status', ConfirmationStatus.saved)
              .having((s) => s.saved, 'saved', saved),
        ],
    verify: (_) {
      verify(
        () => parcels.create(validDraft.copyWithReview(true), batchId: 'b1'),
      ).called(1);
    },
  );

  blocTest<ParcelConfirmationCubit, ParcelConfirmationState>(
    'reports a duplicate tracking number',
    setUp: () {
      when(
        () => parcels.create(any(), batchId: any(named: 'batchId')),
      ).thenThrow(const DuplicateTrackingNumberException('PT123'));
    },
    build: build,
    act: (c) => c.save(),
    expect:
        () => [
          isA<ParcelConfirmationState>().having(
            (s) => s.status,
            'status',
            ConfirmationStatus.saving,
          ),
          isA<ParcelConfirmationState>()
              .having((s) => s.status, 'status', ConfirmationStatus.failure)
              .having(
                (s) => s.failure,
                'failure',
                isA<DuplicateTrackingNumberException>(),
              ),
        ],
  );

  blocTest<ParcelConfirmationCubit, ParcelConfirmationState>(
    'fails with NoActiveBatchException when no batch is active',
    setUp: () {
      when(() => batches.watchActive()).thenAnswer((_) => Stream.value(null));
    },
    build: build,
    act: (c) => c.save(),
    skip: 1,
    expect:
        () => [
          isA<ParcelConfirmationState>().having(
            (s) => s.failure,
            'failure',
            isA<NoActiveBatchException>(),
          ),
        ],
    verify: (_) {
      verifyNever(() => parcels.create(any(), batchId: any(named: 'batchId')));
    },
  );

  blocTest<ParcelConfirmationCubit, ParcelConfirmationState>(
    'validation errors block saving',
    build: build,
    act: (c) {
      c.changed(
        const ParcelDraft(
          trackingNumber: 'PT123',
          recipientName: 'Ana',
          street: 'Rua',
          buildingNumber: '1',
          postalCode: '30001',
          city: 'Coimbra',
        ),
      );
      return c.save();
    },
    expect:
        () => [
          isA<ParcelConfirmationState>().having(
            (s) => s.showErrors,
            'showErrors',
            isFalse,
          ),
          isA<ParcelConfirmationState>()
              .having((s) => s.showErrors, 'showErrors', isTrue)
              .having((s) => s.status, 'status', ConfirmationStatus.editing)
              .having((s) => s.validation.errors.keys, 'errors', [
                ParcelField.postalCode,
              ]),
        ],
    verify: (_) {
      verifyNever(() => parcels.create(any(), batchId: any(named: 'batchId')));
    },
  );

  blocTest<ParcelConfirmationCubit, ParcelConfirmationState>(
    'edit mode updates the existing parcel',
    setUp: () {
      when(
        () => parcels.updateDetails(any(), any()),
      ).thenAnswer((_) async => saved);
    },
    build: () => ParcelConfirmationCubit.edit(parcel: saved, parcels: parcels),
    act: (c) => c.save(),
    skip: 1,
    expect:
        () => [
          isA<ParcelConfirmationState>().having(
            (s) => s.status,
            'status',
            ConfirmationStatus.saved,
          ),
        ],
    verify: (_) {
      verify(() => parcels.updateDetails('p1', saved.toDraft())).called(1);
    },
  );

  test('does not emit when closed while saving', () async {
    final pendingSave = Completer<Parcel>();
    when(
      () => parcels.create(any(), batchId: any(named: 'batchId')),
    ).thenAnswer((_) => pendingSave.future);
    final cubit = build();
    final states = <ParcelConfirmationState>[];
    cubit.stream.listen(states.add);

    final save = cubit.save();
    await pumpEventQueue();
    await cubit.close();
    pendingSave.complete(saved);

    await expectLater(save, completes);
    expect(states.map((s) => s.status), [ConfirmationStatus.saving]);
  });

  test('an extraction warning clears once its field is edited', () {
    final cubit = build();
    cubit.changed(validDraft.copyWithReview(true));
    expect(cubit.state.fieldWarnings, {ParcelField.floor: 'Piso ambíguo.'});

    cubit.changed(
      const ParcelDraft(
        trackingNumber: 'PT123',
        recipientName: 'Ana Silva',
        street: 'Rua da Sofia',
        buildingNumber: '10',
        postalCode: '3000-123',
        city: 'Coimbra',
        floor: '3',
        apartment: 'ESQ',
        requiresReview: true,
      ),
    );
    expect(cubit.state.fieldWarnings, isEmpty);
    expect(cubit.state.generalWarnings, ['Leitura fraca.']);
  });

  test(
    'a confirmed save persists even if closed while resolving the batch',
    () async {
      final active = StreamController<DeliveryBatch?>();
      when(() => batches.watchActive()).thenAnswer((_) => active.stream);
      when(
        () => parcels.create(any(), batchId: any(named: 'batchId')),
      ).thenAnswer((_) async => saved);
      final cubit = build();

      final save = cubit.save();
      await cubit.close();
      active.add(batch);

      await expectLater(save, completes);
      verify(() => parcels.create(any(), batchId: 'b1')).called(1);
      await active.close();
    },
  );

  group('courier-typed floor is stored in canonical form', () {
    ParcelDraft typed(String floor, {String? apartment}) => ParcelDraft(
      trackingNumber: 'PT123',
      recipientName: 'Ana Silva',
      street: 'Rua da Sofia',
      buildingNumber: '10',
      postalCode: '3000-123',
      city: 'Coimbra',
      floor: floor,
      apartment: apartment,
    );

    Future<ParcelDraft> savedDraftFor(ParcelDraft draft) async {
      when(
        () => parcels.create(any(), batchId: any(named: 'batchId')),
      ).thenAnswer((_) async => parcel('p1'));
      final cubit = build()..changed(draft);
      await cubit.save();
      return verify(
            () => parcels.create(captureAny(), batchId: 'b1'),
          ).captured.single
          as ParcelDraft;
    }

    test('"R/C" → RC', () async {
      expect((await savedDraftFor(typed('R/C'))).floor, 'RC');
    });

    test('"2 Esq" with no apartment → floor 2, apartment ESQ', () async {
      final saved = await savedDraftFor(typed('2 Esq'));
      expect(saved.floor, '2');
      expect(saved.apartment, 'ESQ');
    });

    test('a typed apartment is kept with the one in the floor text', () async {
      final saved = await savedDraftFor(typed('2 Esq', apartment: 'B'));
      expect(saved.floor, '2');
      expect(saved.apartment, 'B ESQ');
    });

    test('a typed apartment is stored uppercased', () async {
      final saved = await savedDraftFor(typed('3', apartment: ' esq '));
      expect(saved.apartment, 'ESQ');
    });

    test('unrecognised floor text is kept', () async {
      final saved = await savedDraftFor(typed('Mezanino Esq', apartment: 'B'));
      expect(saved.floor, 'MEZANINO ESQ');
      expect(saved.apartment, 'B ESQ');
    });

    test('editing a parcel canonicalises the floor too', () async {
      final existing = parcel('p1');
      when(
        () => parcels.updateDetails(any(), any()),
      ).thenAnswer((_) async => existing);
      final cubit = ParcelConfirmationCubit.edit(
        parcel: existing,
        parcels: parcels,
      )..changed(typed('R/C Dto'));
      await cubit.save();
      final saved =
          verify(
                () => parcels.updateDetails('p1', captureAny()),
              ).captured.single
              as ParcelDraft;
      expect(saved.floor, 'RC');
      expect(saved.apartment, 'DTO');
    });

    test(
      'a side word in the floor field is kept beside a typed apartment',
      () async {
        final saved = await savedDraftFor(typed('Esq', apartment: 'b'));
        expect(saved.floor, isNull);
        expect(saved.apartment, 'B ESQ');
      },
    );

    test(
      'a typed apartment loses its diacritics like extracted ones',
      () async {
        final saved = await savedDraftFor(typed('2', apartment: 'Trás'));
        expect(saved.apartment, 'TRAS');
      },
    );

    test('canonical values stay unchanged; blank → unknown', () async {
      expect((await savedDraftFor(typed('CAVE2'))).floor, 'CAVE2');
      expect((await savedDraftFor(typed('  '))).floor, isNull);
    });
  });
}

extension on ParcelDraft {
  ParcelDraft copyWithReview(bool review) => ParcelDraft(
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
    requiresReview: review,
  );
}
