import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel_repository.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/camera/barcode_camera.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/camera/label_camera.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/extraction/extracted_parcel_data.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/extraction/parcel_data_extractor.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/ocr_result.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/ocr_service.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/scan_draft.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/scan_log.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/scan_log_repository.dart';
import 'package:smart_delivery_organizer/features/scanning/presentation/scanner_cubit.dart';
import 'package:smart_delivery_organizer/features/scanning/presentation/scanner_state.dart';

class _MockBarcodeCamera extends Mock implements BarcodeCamera {}

class _MockLabelCamera extends Mock implements LabelCamera {}

class _MockOcrService extends Mock implements OcrService {}

class _MockExtractor extends Mock implements ParcelDataExtractor {}

class _MockParcelRepository extends Mock implements ParcelRepository {}

class _MockScanLogRepository extends Mock implements ScanLogRepository {}

class _FakeParcel extends Fake implements Parcel {}

const _tracking = '05123456789012';
const _read = TrackingRead(_tracking, 'code128');
const _barcode = DetectedBarcode(_tracking, 'code128');
const _imagePath = '/tmp/label.jpg';
const _ocr = OcrResult(fullText: 'MARIA SILVA', blocks: []);
const _extracted = ExtractedParcelData(
  recipientName: 'MARIA SILVA',
  rawText: 'MARIA SILVA',
);
const _detected = ScannerBarcodeDetected(_read, isDuplicate: false);
const _completedWithoutOcr = ScannerCompleted(
  ScanDraft(trackingNumber: _tracking, barcodeFormat: 'code128'),
);

/// Lets queued microtasks and stream events run.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _MockBarcodeCamera barcodeCamera;
  late _MockLabelCamera labelCamera;
  late _MockOcrService ocr;
  late _MockExtractor extractor;
  late _MockParcelRepository parcels;
  late _MockScanLogRepository scanLogs;
  late StreamController<DetectedBarcode> detections;
  late List<String> deleted;

  setUpAll(() {
    registerFallbackValue(_ocr);
    registerFallbackValue(ScanStatus.success);
  });

  setUp(() {
    barcodeCamera = _MockBarcodeCamera();
    labelCamera = _MockLabelCamera();
    ocr = _MockOcrService();
    extractor = _MockExtractor();
    parcels = _MockParcelRepository();
    scanLogs = _MockScanLogRepository();
    detections = StreamController<DetectedBarcode>.broadcast();
    deleted = [];

    when(() => barcodeCamera.detections).thenAnswer((_) => detections.stream);
    when(() => barcodeCamera.start()).thenAnswer((_) async {});
    when(() => barcodeCamera.stop()).thenAnswer((_) async {});
    when(() => barcodeCamera.dispose()).thenAnswer((_) async {});
    when(() => labelCamera.open()).thenAnswer((_) async {});
    when(() => labelCamera.capture()).thenAnswer((_) async => _imagePath);
    when(() => labelCamera.close()).thenAnswer((_) async {});
    when(() => ocr.recognize(any())).thenAnswer((_) async => _ocr);
    when(() => extractor.extract(any())).thenReturn(_extracted);
    when(
      () => parcels.findByTrackingNumber(any()),
    ).thenAnswer((_) async => null);
    when(
      () => scanLogs.add(
        trackingNumber: any(named: 'trackingNumber'),
        status: any(named: 'status'),
        errorMessage: any(named: 'errorMessage'),
      ),
    ).thenAnswer((_) async {});
  });

  tearDown(() => detections.close());

  ScannerCubit build() => ScannerCubit(
    barcodeCamera: barcodeCamera,
    labelCamera: labelCamera,
    ocrService: ocr,
    extractor: extractor,
    parcelRepository: parcels,
    scanLogRepository: scanLogs,
    deleteFile: (path) async => deleted.add(path),
  );

  Future<void> detect([DetectedBarcode barcode = _barcode]) async {
    detections.add(barcode);
    await _settle();
  }

  Future<void> toCapturingLabel(ScannerCubit cubit) async {
    await detect();
    await cubit.openLabelCamera();
  }

  void verifyLogged(ScanStatus status, {String? trackingNumber}) => verify(
    () => scanLogs.add(
      trackingNumber: trackingNumber,
      status: status,
      errorMessage: any(named: 'errorMessage'),
    ),
  ).called(1);

  void verifyNeverLogged(ScanStatus status) => verifyNever(
    () => scanLogs.add(
      trackingNumber: any(named: 'trackingNumber'),
      status: status,
      errorMessage: any(named: 'errorMessage'),
    ),
  );

  group('camera start', () {
    blocTest<ScannerCubit, ScannerState>(
      'permission denied → non-recoverable failure',
      setUp: () {
        when(
          () => barcodeCamera.start(),
        ).thenThrow(const CameraPermissionDeniedException());
      },
      build: build,
      act: (cubit) => cubit.start(),
      expect:
          () => [
            const ScannerFailure(
              CameraPermissionDeniedException(),
              recoverable: false,
            ),
          ],
    );

    blocTest<ScannerCubit, ScannerState>(
      'camera unavailable → recoverable failure',
      setUp: () {
        when(
          () => barcodeCamera.start(),
        ).thenThrow(const CameraUnavailableException());
      },
      build: build,
      act: (cubit) => cubit.start(),
      expect:
          () => [
            const ScannerFailure(
              CameraUnavailableException(),
              recoverable: true,
            ),
          ],
    );

    blocTest<ScannerCubit, ScannerState>(
      'resume during the first start joins it; a denied start leaves no '
      'camera running',
      build: build,
      act: (cubit) async {
        final starting = Completer<void>();
        when(() => barcodeCamera.start()).thenAnswer((_) => starting.future);
        final first = cubit.start();
        await _settle();
        final resumed = cubit.onAppResumed();
        starting.completeError(const CameraPermissionDeniedException());
        await Future.wait([first, resumed]);
        await _settle();
      },
      expect:
          () => [
            const ScannerFailure(
              CameraPermissionDeniedException(),
              recoverable: false,
            ),
          ],
      verify: (_) => verify(() => barcodeCamera.start()).called(1),
    );

    blocTest<ScannerCubit, ScannerState>(
      'manual entry is accepted after a camera failure',
      setUp: () {
        when(
          () => barcodeCamera.start(),
        ).thenThrow(const CameraPermissionDeniedException());
      },
      build: build,
      act: (cubit) async {
        await cubit.start();
        await cubit.submitManualTracking('AB123456');
      },
      skip: 1,
      expect:
          () => [
            const ScannerBarcodeDetected(
              TrackingRead('AB123456'),
              isDuplicate: false,
            ),
          ],
    );
  });

  group('barcode detection', () {
    blocTest<ScannerCubit, ScannerState>(
      'a tracking number already registered → duplicate, logged',
      setUp: () {
        when(
          () => parcels.findByTrackingNumber(_tracking),
        ).thenAnswer((_) async => _FakeParcel());
      },
      build: build,
      act: (_) => detect(),
      expect: () => [const ScannerBarcodeDetected(_read, isDuplicate: true)],
      verify:
          (_) => verifyLogged(ScanStatus.duplicate, trackingNumber: _tracking),
    );

    blocTest<ScannerCubit, ScannerState>(
      'after a read the scanner is paused',
      build: build,
      act: (_) => detect(),
      expect: () => [_detected],
      verify: (_) => verify(() => barcodeCamera.stop()).called(1),
    );

    blocTest<ScannerCubit, ScannerState>(
      'the same duplicate value is processed once per session',
      setUp: () {
        when(
          () => parcels.findByTrackingNumber(_tracking),
        ).thenAnswer((_) async => _FakeParcel());
      },
      build: build,
      act: (cubit) async {
        detections
          ..add(_barcode)
          ..add(_barcode);
        await _settle();
        await cubit.resumeScanning();
        await detect();
      },
      expect:
          () => [
            const ScannerBarcodeDetected(_read, isDuplicate: true),
            const ScannerScanning(),
          ],
      verify:
          (_) =>
              verify(() => parcels.findByTrackingNumber(_tracking)).called(1),
    );

    blocTest<ScannerCubit, ScannerState>(
      'a second barcode during the duplicate lookup is ignored',
      build: build,
      act: (cubit) async {
        final lookup = Completer<Parcel?>();
        when(
          () => parcels.findByTrackingNumber(_tracking),
        ).thenAnswer((_) => lookup.future);
        await detect();
        await detect(const DetectedBarcode('OTHER123', 'code39'));
        lookup.complete(null);
        await _settle();
      },
      expect: () => [_detected],
      verify:
          (_) => verifyNever(() => parcels.findByTrackingNumber('OTHER123')),
    );

    blocTest<ScannerCubit, ScannerState>(
      'a failed lookup can be retried with the same barcode',
      setUp: () {
        var calls = 0;
        when(() => parcels.findByTrackingNumber(_tracking)).thenAnswer((
          _,
        ) async {
          if (calls++ == 0) throw const DatabaseException();
          return null;
        });
      },
      build: build,
      act: (cubit) async {
        await detect();
        await cubit.resumeScanning();
        await detect();
      },
      expect:
          () => [
            const ScannerFailure(DatabaseException(), recoverable: true),
            const ScannerScanning(),
            _detected,
          ],
    );

    blocTest<ScannerCubit, ScannerState>(
      'a lookup error of any type is a recoverable failure',
      setUp: () {
        when(
          () => parcels.findByTrackingNumber(_tracking),
        ).thenThrow(StateError('driver'));
      },
      build: build,
      act: (_) => detect(),
      expect:
          () => [
            isA<ScannerFailure>()
                .having((f) => f.recoverable, 'recoverable', isTrue)
                .having((f) => f.read, 'read', isNull),
          ],
    );
  });

  group('scanner released on failure', () {
    blocTest<ScannerCubit, ScannerState>(
      'a failed lookup stops the barcode camera',
      setUp: () {
        when(
          () => parcels.findByTrackingNumber(_tracking),
        ).thenThrow(const DatabaseException());
      },
      build: build,
      act: (_) => detect(),
      expect:
          () => [const ScannerFailure(DatabaseException(), recoverable: true)],
      verify: (_) => verify(() => barcodeCamera.stop()).called(1),
    );

    blocTest<ScannerCubit, ScannerState>(
      'app paused in a failure releases the barcode camera',
      setUp: () {
        when(
          () => barcodeCamera.start(),
        ).thenThrow(const CameraUnavailableException());
      },
      build: build,
      act: (cubit) async {
        await cubit.start();
        await cubit.onAppPaused();
      },
      skip: 1,
      verify: (_) => verify(() => barcodeCamera.stop()).called(1),
    );
  });

  group('scanned value validation', () {
    const address = 'RUA DO OURO 12, 1100-060 LISBOA';

    blocTest<ScannerCubit, ScannerState>(
      'a value that is not a tracking number is rejected, logged without it',
      build: build,
      act: (_) => detect(const DetectedBarcode(address, 'code128')),
      expect: () => [const ScannerScanning(invalidBarcodeRead: true)],
      verify: (_) {
        verifyNever(() => parcels.findByTrackingNumber(any()));
        final logged =
            verify(
              () => scanLogs.add(
                trackingNumber: captureAny(named: 'trackingNumber'),
                status: ScanStatus.barcodeFailed,
                errorMessage: captureAny(named: 'errorMessage'),
              ),
            ).captured;
        expect(logged[0], isNull);
        expect('${logged[1]}', isNot(contains('OURO')));
      },
    );

    test('an invalid value is logged once per distinct value', () async {
      final cubit = build();
      await detect(const DetectedBarcode(address, 'code128'));
      await detect(const DetectedBarcode(address, 'code128'));
      await detect(const DetectedBarcode('12-34', 'code128'));

      verify(
        () => scanLogs.add(
          trackingNumber: null,
          status: ScanStatus.barcodeFailed,
          errorMessage: 'not_a_tracking_number',
        ),
      ).called(2);
      await cubit.close();
    });

    blocTest<ScannerCubit, ScannerState>(
      'a valid scanned value is normalised like manual entry',
      build: build,
      act: (_) => detect(const DetectedBarcode('ab123456', 'code39')),
      expect:
          () => [
            const ScannerBarcodeDetected(
              TrackingRead('AB123456', 'code39'),
              isDuplicate: false,
            ),
          ],
    );
  });

  group('manual tracking entry', () {
    test('parseTrackingNumber trims, uppercases and accepts 6–40 alnum', () {
      expect(parseTrackingNumber('  ab12cd34 '), 'AB12CD34');
      expect(parseTrackingNumber('A' * 40), 'A' * 40);
      expect(parseTrackingNumber('ABC12'), isNull);
      expect(parseTrackingNumber('A' * 41), isNull);
      expect(parseTrackingNumber('AB-123456'), isNull);
      expect(parseTrackingNumber('   '), isNull);
    });

    test('a %-prefixed 28-char carrier value is kept as read; address text '
        'is still rejected', () {
      const dpdLike = '%0001100060123456789012345PT';
      expect(dpdLike.length, 28);
      expect(parseTrackingNumber(dpdLike), dpdLike);
      expect(parseTrackingNumber('RUA DO OURO 12, 1100-060 LISBOA'), isNull);
      expect(parseTrackingNumber('1100-060'), isNull);
      expect(parseTrackingNumber('AB 123456'), isNull);
    });

    late ManualEntryResult result;

    blocTest<ScannerCubit, ScannerState>(
      'a valid number is normalised and goes through the duplicate check',
      build: build,
      act:
          (cubit) async =>
              result = await cubit.submitManualTracking(' ab123456 '),
      expect:
          () => [
            const ScannerBarcodeDetected(
              TrackingRead('AB123456'),
              isDuplicate: false,
            ),
          ],
      verify: (_) {
        expect(result, ManualEntryResult.accepted);
        verify(() => parcels.findByTrackingNumber('AB123456')).called(1);
      },
    );

    blocTest<ScannerCubit, ScannerState>(
      'a typed duplicate is shown as duplicate and logged',
      setUp: () {
        when(
          () => parcels.findByTrackingNumber('AB123456'),
        ).thenAnswer((_) async => _FakeParcel());
      },
      build: build,
      act: (cubit) => cubit.submitManualTracking('AB123456'),
      expect:
          () => [
            const ScannerBarcodeDetected(
              TrackingRead('AB123456'),
              isDuplicate: true,
            ),
          ],
      verify:
          (_) => verifyLogged(ScanStatus.duplicate, trackingNumber: 'AB123456'),
    );

    blocTest<ScannerCubit, ScannerState>(
      'an invalid number is rejected without any state change',
      build: build,
      act: (cubit) async => result = await cubit.submitManualTracking('ab'),
      expect: () => <ScannerState>[],
      verify: (_) {
        expect(result, ManualEntryResult.invalid);
        verifyNever(() => parcels.findByTrackingNumber(any()));
      },
    );

    blocTest<ScannerCubit, ScannerState>(
      'not accepted while a parcel is in the workflow',
      build: build,
      act: (cubit) async {
        await detect();
        result = await cubit.submitManualTracking('AB123456');
      },
      expect: () => [_detected],
      verify: (_) => expect(result, ManualEntryResult.unavailable),
    );
  });

  group('label capture', () {
    blocTest<ScannerCubit, ScannerState>(
      'barcode → photo → OCR → completed draft with extracted data',
      build: build,
      act: (cubit) async {
        await toCapturingLabel(cubit);
        await cubit.captureLabel();
      },
      expect:
          () => [
            _detected,
            const ScannerOpeningLabelCamera(_read),
            const ScannerCapturingLabel(_read),
            const ScannerCapturingPhoto(_read),
            const ScannerProcessingOcr(_read),
            const ScannerCompleted(
              ScanDraft(
                trackingNumber: _tracking,
                barcodeFormat: 'code128',
                extracted: _extracted,
              ),
            ),
          ],
      verify: (_) {
        // One camera owner at a time: scanner released before label camera.
        verifyInOrder([
          () => barcodeCamera.stop(),
          () => labelCamera.open(),
          () => labelCamera.capture(),
          () => labelCamera.close(),
          () => ocr.recognize(_imagePath),
        ]);
        expect(deleted, [_imagePath]);
        verifyLogged(ScanStatus.success, trackingNumber: _tracking);
      },
    );

    blocTest<ScannerCubit, ScannerState>(
      'OCR failure → empty form, photo deleted, ocrFailed logged without text',
      setUp: () {
        when(
          () => ocr.recognize(any()),
        ).thenThrow(const OcrFailureException('MARIA SILVA blurred'));
      },
      build: build,
      act: (cubit) async {
        await toCapturingLabel(cubit);
        await cubit.captureLabel();
      },
      skip: 4,
      expect: () => [const ScannerProcessingOcr(_read), _completedWithoutOcr],
      verify: (_) {
        expect(deleted, [_imagePath]);
        final message =
            verify(
              () => scanLogs.add(
                trackingNumber: _tracking,
                status: ScanStatus.ocrFailed,
                errorMessage: captureAny(named: 'errorMessage'),
              ),
            ).captured.single;
        expect('$message', isNot(contains('MARIA')));
        verifyNeverLogged(ScanStatus.success);
      },
    );

    blocTest<ScannerCubit, ScannerState>(
      'extraction crash is treated as OCR failure — the parcel is kept',
      setUp: () {
        when(() => extractor.extract(any())).thenThrow(UnimplementedError());
      },
      build: build,
      act: (cubit) async {
        await toCapturingLabel(cubit);
        await cubit.captureLabel();
      },
      skip: 5,
      expect: () => [_completedWithoutOcr],
      verify: (_) => expect(deleted, [_imagePath]),
    );

    blocTest<ScannerCubit, ScannerState>(
      'a failing photo delete does not strand the flow',
      build:
          () => ScannerCubit(
            barcodeCamera: barcodeCamera,
            labelCamera: labelCamera,
            ocrService: ocr,
            extractor: extractor,
            parcelRepository: parcels,
            scanLogRepository: scanLogs,
            deleteFile: (_) async => throw StateError('fs'),
          ),
      act: (cubit) async {
        await toCapturingLabel(cubit);
        await cubit.captureLabel();
      },
      skip: 5,
      expect: () => [isA<ScannerCompleted>()],
    );

    blocTest<ScannerCubit, ScannerState>(
      'a failing label camera release does not strand the flow',
      setUp: () {
        when(() => labelCamera.close()).thenThrow(StateError('close'));
      },
      build: build,
      act: (cubit) async {
        await toCapturingLabel(cubit);
        await cubit.captureLabel();
      },
      skip: 5,
      expect: () => [isA<ScannerCompleted>()],
      verify: (_) => expect(deleted, [_imagePath]),
    );

    blocTest<ScannerCubit, ScannerState>(
      'a failing scan log write never blocks the courier',
      setUp: () {
        when(
          () => scanLogs.add(
            trackingNumber: any(named: 'trackingNumber'),
            status: any(named: 'status'),
            errorMessage: any(named: 'errorMessage'),
          ),
        ).thenThrow(StateError('db'));
      },
      build: build,
      act: (cubit) async {
        await toCapturingLabel(cubit);
        await cubit.captureLabel();
      },
      skip: 5,
      expect: () => [isA<ScannerCompleted>()],
    );
  });

  group('overlapping camera operations', () {
    blocTest<ScannerCubit, ScannerState>(
      'double tap on "Fotografar etiqueta" opens the camera once',
      build: build,
      act: (cubit) async {
        await detect();
        await Future.wait([cubit.openLabelCamera(), cubit.openLabelCamera()]);
      },
      skip: 1,
      expect:
          () => [
            const ScannerOpeningLabelCamera(_read),
            const ScannerCapturingLabel(_read),
          ],
      verify: (_) => verify(() => labelCamera.open()).called(1),
    );

    blocTest<ScannerCubit, ScannerState>(
      'double tap on the shutter takes one photo',
      build: build,
      act: (cubit) async {
        await toCapturingLabel(cubit);
        await Future.wait([cubit.captureLabel(), cubit.captureLabel()]);
      },
      skip: 3,
      verify: (_) {
        verify(() => labelCamera.capture()).called(1);
        verify(() => ocr.recognize(any())).called(1);
      },
    );

    blocTest<ScannerCubit, ScannerState>(
      'double tap on "Continuar sem foto" completes and logs once',
      build: build,
      act: (cubit) async {
        await detect();
        await Future.wait([
          cubit.continueWithoutPhoto(),
          cubit.continueWithoutPhoto(),
        ]);
      },
      skip: 1,
      expect: () => [_completedWithoutOcr],
      verify:
          (_) => verifyLogged(ScanStatus.success, trackingNumber: _tracking),
    );

    blocTest<ScannerCubit, ScannerState>(
      '"Ler outra encomenda" during open: scanner restarts only after the '
      'label camera is released',
      build: build,
      act: (cubit) async {
        final opening = Completer<void>();
        when(() => labelCamera.open()).thenAnswer((_) => opening.future);
        await detect();
        unawaited(cubit.openLabelCamera());
        await _settle();
        final resuming = cubit.resumeScanning();
        await _settle();
        verifyNever(() => barcodeCamera.start());

        opening.complete();
        await resuming;
      },
      skip: 1,
      expect:
          () => [
            const ScannerOpeningLabelCamera(_read),
            const ScannerScanning(),
          ],
      verify: (_) {
        verifyInOrder([
          () => labelCamera.open(),
          () => labelCamera.close(),
          () => barcodeCamera.start(),
        ]);
        verifyLogged(ScanStatus.cancelled, trackingNumber: _tracking);
      },
    );

    test(
      'closing during open releases the label camera once open returns',
      () async {
        final opening = Completer<void>();
        when(() => labelCamera.open()).thenAnswer((_) => opening.future);
        final cubit = build();
        final states = <ScannerState>[];
        final sub = cubit.stream.listen(states.add);
        await detect();
        unawaited(cubit.openLabelCamera());
        await _settle();

        final closing = cubit.close();
        await _settle();
        verifyNever(() => barcodeCamera.dispose());
        opening.complete();
        await closing;
        await sub.cancel();

        verifyInOrder([
          () => labelCamera.open(),
          () => labelCamera.close(),
          () => barcodeCamera.dispose(),
        ]);
        expect(states, isNot(contains(const ScannerCapturingLabel(_read))));
        verifyLogged(ScanStatus.cancelled, trackingNumber: _tracking);
      },
    );

    blocTest<ScannerCubit, ScannerState>(
      'app paused during open: camera released when open returns, back to '
      'the read barcode',
      build: build,
      act: (cubit) async {
        final opening = Completer<void>();
        when(() => labelCamera.open()).thenAnswer((_) => opening.future);
        await detect();
        final open = cubit.openLabelCamera();
        await _settle();
        await cubit.onAppPaused();
        opening.complete();
        await open;
        verify(() => labelCamera.close()).called(1);
      },
      skip: 1,
      expect: () => [const ScannerOpeningLabelCamera(_read), _detected],
    );
  });

  group('without photo', () {
    blocTest<ScannerCubit, ScannerState>(
      '"Continuar sem foto" completes with an empty form',
      build: build,
      act: (cubit) async {
        await detect();
        await cubit.continueWithoutPhoto();
      },
      skip: 1,
      expect: () => [_completedWithoutOcr],
      verify: (_) {
        verifyNever(() => labelCamera.open());
        verifyLogged(ScanStatus.success, trackingNumber: _tracking);
      },
    );

    blocTest<ScannerCubit, ScannerState>(
      'a duplicate cannot proceed to photo or form',
      setUp: () {
        when(
          () => parcels.findByTrackingNumber(_tracking),
        ).thenAnswer((_) async => _FakeParcel());
      },
      build: build,
      act: (cubit) async {
        await detect();
        await cubit.openLabelCamera();
        await cubit.continueWithoutPhoto();
      },
      skip: 1,
      expect: () => <ScannerState>[],
      verify: (_) => verifyNever(() => labelCamera.open()),
    );

    blocTest<ScannerCubit, ScannerState>(
      'label camera failure keeps the tracking number; can continue',
      setUp: () {
        when(
          () => labelCamera.open(),
        ).thenThrow(const CameraUnavailableException());
      },
      build: build,
      act: (cubit) async {
        await toCapturingLabel(cubit);
        await cubit.continueWithoutPhoto();
      },
      skip: 2,
      expect:
          () => [
            const ScannerFailure(
              CameraUnavailableException(),
              recoverable: true,
              read: _read,
            ),
            _completedWithoutOcr,
          ],
    );

    blocTest<ScannerCubit, ScannerState>(
      'capture failure releases the label camera and keeps the tracking number',
      setUp: () {
        when(
          () => labelCamera.capture(),
        ).thenThrow(const CameraUnavailableException());
      },
      build: build,
      act: (cubit) async {
        await toCapturingLabel(cubit);
        await cubit.captureLabel();
        verify(() => labelCamera.close()).called(1);
      },
      skip: 4,
      expect:
          () => [
            const ScannerFailure(
              CameraUnavailableException(),
              recoverable: true,
              read: _read,
            ),
          ],
      verify: (_) => expect(deleted, isEmpty),
    );
  });

  group('interruption and lifecycle', () {
    test(
      'closing mid-workflow logs cancelled and releases both cameras',
      () async {
        final cubit = build();
        await detect();

        await cubit.close();

        verifyLogged(ScanStatus.cancelled, trackingNumber: _tracking);
        verify(() => barcodeCamera.dispose()).called(1);
        verify(() => labelCamera.close()).called(1);
      },
    );

    test('closing while idle logs nothing', () async {
      await build().close();

      verifyNever(
        () => scanLogs.add(
          trackingNumber: any(named: 'trackingNumber'),
          status: any(named: 'status'),
          errorMessage: any(named: 'errorMessage'),
        ),
      );
    });

    test(
      'closing during OCR: photo still deleted, nothing emitted after close',
      () async {
        final recognition = Completer<OcrResult>();
        when(() => ocr.recognize(any())).thenAnswer((_) => recognition.future);
        final cubit = build();
        await toCapturingLabel(cubit);
        final capture = cubit.captureLabel();
        await _settle();

        await cubit.close();
        recognition.complete(_ocr);
        await capture;

        expect(deleted, [_imagePath]);
        verifyLogged(ScanStatus.cancelled, trackingNumber: _tracking);
        verifyNeverLogged(ScanStatus.success);
      },
    );

    blocTest<ScannerCubit, ScannerState>(
      'leaving a read parcel logs it cancelled; it can be scanned again',
      build: build,
      act: (cubit) async {
        await detect();
        await cubit.resumeScanning();
        verifyLogged(ScanStatus.cancelled, trackingNumber: _tracking);
        await detect();
      },
      expect: () => [_detected, const ScannerScanning(), _detected],
    );

    blocTest<ScannerCubit, ScannerState>(
      'app paused while scanning stops the scanner; resumed restarts it',
      build: build,
      act: (cubit) async {
        await cubit.onAppPaused();
        await cubit.onAppResumed();
      },
      expect: () => <ScannerState>[],
      verify:
          (_) => verifyInOrder([
            () => barcodeCamera.stop(),
            () => barcodeCamera.start(),
          ]),
    );

    blocTest<ScannerCubit, ScannerState>(
      'app paused during label capture releases the label camera',
      build: build,
      act: (cubit) async {
        await toCapturingLabel(cubit);
        await cubit.onAppPaused();
        verify(() => labelCamera.close()).called(1);
      },
      skip: 3,
      expect: () => [_detected],
    );

    blocTest<ScannerCubit, ScannerState>(
      'returning from settings after a permission denial retries the camera',
      setUp: () {
        var calls = 0;
        when(() => barcodeCamera.start()).thenAnswer((_) async {
          if (calls++ == 0) throw const CameraPermissionDeniedException();
        });
      },
      build: build,
      act: (cubit) async {
        await cubit.start();
        await cubit.onAppResumed();
      },
      expect:
          () => [
            const ScannerFailure(
              CameraPermissionDeniedException(),
              recoverable: false,
            ),
            const ScannerScanning(),
          ],
    );

    test('barcode decode errors are logged once, with a fixed code', () async {
      final cubit = build();
      detections
        ..addError(Exception('decode RUA X'))
        ..addError(Exception('decode RUA X'));
      await _settle();

      verify(
        () => scanLogs.add(
          trackingNumber: null,
          status: ScanStatus.barcodeFailed,
          errorMessage: 'decode_error',
        ),
      ).called(1);
      await cubit.close();
    });

    test('torch toggles on the barcode camera', () async {
      when(() => barcodeCamera.toggleTorch()).thenAnswer((_) async {});
      final cubit = build();

      await cubit.toggleTorch();

      verify(() => barcodeCamera.toggleTorch()).called(1);
      await cubit.close();
    });
  });
}
