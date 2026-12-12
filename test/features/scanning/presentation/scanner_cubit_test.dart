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
const _imagePath = '/tmp/label.jpg';
const _ocr = OcrResult(fullText: 'MARIA SILVA', blocks: []);
const _extracted = ExtractedParcelData(
  recipientName: 'MARIA SILVA',
  rawText: 'MARIA SILVA',
);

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

  void verifyLogged(ScanStatus status, {String? trackingNumber}) => verify(
    () => scanLogs.add(
      trackingNumber: trackingNumber,
      status: status,
      errorMessage: any(named: 'errorMessage'),
    ),
  ).called(1);

  group('camera start', () {
    blocTest<ScannerCubit, ScannerState>(
      'permission denied → non-recoverable failure (manual entry still possible)',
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
              trackingNumber: 'AB123456',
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
      act:
          (cubit) =>
              detections.add(const DetectedBarcode(_tracking, 'code128')),
      expect:
          () => [
            const ScannerBarcodeDetected(
              trackingNumber: _tracking,
              format: 'code128',
              isDuplicate: true,
            ),
          ],
      verify:
          (_) => verifyLogged(ScanStatus.duplicate, trackingNumber: _tracking),
    );
    blocTest<ScannerCubit, ScannerState>(
      'the same barcode value is processed once per session',
      setUp: () {
        when(
          () => parcels.findByTrackingNumber(_tracking),
        ).thenAnswer((_) async => _FakeParcel());
      },
      build: build,
      act: (cubit) async {
        detections
          ..add(const DetectedBarcode(_tracking, 'code128'))
          ..add(const DetectedBarcode(_tracking, 'code128'));
        await Future<void>.delayed(Duration.zero);
        await cubit.resumeScanning();
        detections.add(const DetectedBarcode(_tracking, 'code128'));
      },
      expect:
          () => [
            const ScannerBarcodeDetected(
              trackingNumber: _tracking,
              format: 'code128',
              isDuplicate: true,
            ),
            const ScannerScanning(),
          ],
      verify: (_) {
        verify(() => parcels.findByTrackingNumber(_tracking)).called(1);
        verify(() => barcodeCamera.start()).called(1);
      },
    );
    blocTest<ScannerCubit, ScannerState>(
      'a second barcode during the duplicate lookup is ignored',
      build: build,
      act: (cubit) async {
        final lookup = Completer<Parcel?>();
        when(
          () => parcels.findByTrackingNumber(_tracking),
        ).thenAnswer((_) => lookup.future);
        detections.add(const DetectedBarcode(_tracking, 'code128'));
        await Future<void>.delayed(Duration.zero);
        detections.add(const DetectedBarcode('OTHER123', 'qrCode'));
        await Future<void>.delayed(Duration.zero);
        lookup.complete(null);
      },
      expect:
          () => [
            const ScannerBarcodeDetected(
              trackingNumber: _tracking,
              format: 'code128',
              isDuplicate: false,
            ),
          ],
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
        detections.add(const DetectedBarcode(_tracking, 'code128'));
        await Future<void>.delayed(Duration.zero);
        await cubit.resumeScanning();
        detections.add(const DetectedBarcode(_tracking, 'code128'));
        await Future<void>.delayed(Duration.zero);
      },
      expect:
          () => [
            const ScannerFailure(DatabaseException(), recoverable: true),
            const ScannerScanning(),
            const ScannerBarcodeDetected(
              trackingNumber: _tracking,
              format: 'code128',
              isDuplicate: false,
            ),
          ],
    );
  });

  group('scanned value validation', () {
    const address = 'RUA DO OURO 12, 1100-060 LISBOA';

    blocTest<ScannerCubit, ScannerState>(
      'a value that is not a tracking number is rejected, logged without it',
      build: build,
      act: (cubit) async {
        detections.add(const DetectedBarcode(address, 'code128'));
        await Future<void>.delayed(Duration.zero);
      },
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

    blocTest<ScannerCubit, ScannerState>(
      'a valid scanned value is normalised like manual entry',
      build: build,
      act:
          (cubit) =>
              detections.add(const DetectedBarcode('ab123456', 'code39')),
      expect:
          () => [
            const ScannerBarcodeDetected(
              trackingNumber: 'AB123456',
              format: 'code39',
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

    late bool accepted;

    blocTest<ScannerCubit, ScannerState>(
      'a valid number is normalised and goes through the duplicate check',
      build: build,
      act:
          (cubit) async =>
              accepted = await cubit.submitManualTracking(' ab123456 '),
      expect:
          () => [
            const ScannerBarcodeDetected(
              trackingNumber: 'AB123456',
              isDuplicate: false,
            ),
          ],
      verify: (_) {
        expect(accepted, isTrue);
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
              trackingNumber: 'AB123456',
              isDuplicate: true,
            ),
          ],
      verify:
          (_) => verifyLogged(ScanStatus.duplicate, trackingNumber: 'AB123456'),
    );

    blocTest<ScannerCubit, ScannerState>(
      'an invalid number is rejected without any state change',
      build: build,
      act: (cubit) async => accepted = await cubit.submitManualTracking('ab'),
      expect: () => <ScannerState>[],
      verify: (_) {
        expect(accepted, isFalse);
        verifyNever(() => parcels.findByTrackingNumber(any()));
      },
    );
  });

  group('label capture', () {
    blocTest<ScannerCubit, ScannerState>(
      'barcode → photo → OCR → completed draft with extracted data',
      build: build,
      act: (cubit) async {
        detections.add(const DetectedBarcode(_tracking, 'code128'));
        await Future<void>.delayed(Duration.zero);
        await cubit.openLabelCamera();
        await cubit.captureLabel();
      },
      expect:
          () => [
            const ScannerBarcodeDetected(
              trackingNumber: _tracking,
              format: 'code128',
              isDuplicate: false,
            ),
            const ScannerCapturingLabel(),
            const ScannerProcessingOcr(),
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
      'OCR failure → completed with empty form, photo deleted, ocrFailed logged',
      setUp: () {
        when(
          () => ocr.recognize(any()),
        ).thenThrow(const OcrFailureException('blurred'));
      },
      build: build,
      act: (cubit) async {
        detections.add(const DetectedBarcode(_tracking, 'code128'));
        await Future<void>.delayed(Duration.zero);
        await cubit.openLabelCamera();
        await cubit.captureLabel();
      },
      skip: 2,
      expect:
          () => [
            const ScannerProcessingOcr(),
            const ScannerCompleted(
              ScanDraft(trackingNumber: _tracking, barcodeFormat: 'code128'),
            ),
          ],
      verify: (_) {
        expect(deleted, [_imagePath]);
        verifyLogged(ScanStatus.ocrFailed, trackingNumber: _tracking);
        verifyNever(
          () => scanLogs.add(
            trackingNumber: any(named: 'trackingNumber'),
            status: ScanStatus.success,
            errorMessage: any(named: 'errorMessage'),
          ),
        );
      },
    );

    blocTest<ScannerCubit, ScannerState>(
      'extraction crash is treated as OCR failure — the parcel is kept',
      setUp: () {
        when(() => extractor.extract(any())).thenThrow(UnimplementedError());
      },
      build: build,
      act: (cubit) async {
        detections.add(const DetectedBarcode(_tracking, 'code128'));
        await Future<void>.delayed(Duration.zero);
        await cubit.openLabelCamera();
        await cubit.captureLabel();
      },
      skip: 3,
      expect:
          () => [
            const ScannerCompleted(
              ScanDraft(trackingNumber: _tracking, barcodeFormat: 'code128'),
            ),
          ],
      verify: (_) => expect(deleted, [_imagePath]),
    );
  });

  group('without photo', () {
    Future<void> detect(ScannerCubit cubit) async {
      detections.add(const DetectedBarcode(_tracking, 'code128'));
      await Future<void>.delayed(Duration.zero);
    }

    const draftWithoutOcr = ScannerCompleted(
      ScanDraft(trackingNumber: _tracking, barcodeFormat: 'code128'),
    );

    blocTest<ScannerCubit, ScannerState>(
      '"Continuar sem foto" completes with an empty form',
      build: build,
      act: (cubit) async {
        await detect(cubit);
        await cubit.continueWithoutPhoto();
      },
      skip: 1,
      expect: () => [draftWithoutOcr],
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
        await detect(cubit);
        await cubit.openLabelCamera();
        await cubit.continueWithoutPhoto();
      },
      skip: 1,
      expect: () => <ScannerState>[],
      verify: (_) => verifyNever(() => labelCamera.open()),
    );

    blocTest<ScannerCubit, ScannerState>(
      'label camera failure keeps the tracking number; can continue without photo',
      setUp: () {
        when(
          () => labelCamera.open(),
        ).thenThrow(const CameraUnavailableException());
      },
      build: build,
      act: (cubit) async {
        await detect(cubit);
        await cubit.openLabelCamera();
        await cubit.continueWithoutPhoto();
      },
      skip: 1,
      expect:
          () => [
            const ScannerFailure(
              CameraUnavailableException(),
              recoverable: true,
              pendingTrackingNumber: _tracking,
            ),
            draftWithoutOcr,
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
        await detect(cubit);
        await cubit.openLabelCamera();
        await cubit.captureLabel();
        verify(() => labelCamera.close()).called(1);
      },
      skip: 2,
      expect:
          () => [
            const ScannerFailure(
              CameraUnavailableException(),
              recoverable: true,
              pendingTrackingNumber: _tracking,
            ),
          ],
      verify: (_) => expect(deleted, isEmpty),
    );
  });

  group('interruption and lifecycle', () {
    Future<void> detect() async {
      detections.add(const DetectedBarcode(_tracking, 'code128'));
      await Future<void>.delayed(Duration.zero);
    }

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
        await detect();
        await cubit.openLabelCamera();
        final capture = cubit.captureLabel();
        await Future<void>.delayed(Duration.zero);

        await cubit.close();
        recognition.complete(_ocr);
        await capture;

        expect(deleted, [_imagePath]);
        verifyLogged(ScanStatus.cancelled, trackingNumber: _tracking);
        verifyNever(
          () => scanLogs.add(
            trackingNumber: any(named: 'trackingNumber'),
            status: ScanStatus.success,
            errorMessage: any(named: 'errorMessage'),
          ),
        );
      },
    );

    blocTest<ScannerCubit, ScannerState>(
      'leaving a read parcel for the next one logs it as cancelled',
      build: build,
      act: (cubit) async {
        await detect();
        await cubit.resumeScanning();
      },
      skip: 1,
      expect: () => [const ScannerScanning()],
      verify:
          (_) => verifyLogged(ScanStatus.cancelled, trackingNumber: _tracking),
    );

    blocTest<ScannerCubit, ScannerState>(
      'app paused while scanning stops the scanner; resumed restarts it',
      build: build,
      act: (cubit) async {
        await cubit.onAppPaused();
        await cubit.onAppResumed();
      },
      expect: () => <ScannerState>[],
      verify: (_) {
        verifyInOrder([
          () => barcodeCamera.stop(),
          () => barcodeCamera.start(),
        ]);
      },
    );

    blocTest<ScannerCubit, ScannerState>(
      'app paused while a read barcode is shown also releases the scanner',
      build: build,
      act: (cubit) async {
        await detect();
        await cubit.onAppPaused();
        verify(() => barcodeCamera.stop()).called(1);
        await cubit.onAppResumed();
        verify(() => barcodeCamera.start()).called(1);
      },
      skip: 1,
      expect: () => <ScannerState>[],
    );

    blocTest<ScannerCubit, ScannerState>(
      'app paused during label capture releases the label camera',
      build: build,
      act: (cubit) async {
        await detect();
        await cubit.openLabelCamera();
        await cubit.onAppPaused();
        verify(() => labelCamera.close()).called(1);
      },
      skip: 2,
      expect:
          () => [
            const ScannerBarcodeDetected(
              trackingNumber: _tracking,
              format: 'code128',
              isDuplicate: false,
            ),
          ],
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

    test('barcode decode errors are logged once as barcodeFailed', () async {
      final cubit = build();
      detections
        ..addError(Exception('decode'))
        ..addError(Exception('decode'));
      await Future<void>.delayed(Duration.zero);

      verifyLogged(ScanStatus.barcodeFailed);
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
