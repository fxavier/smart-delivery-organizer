import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel_repository.dart';
import 'package:smart_delivery_organizer/features/scanning/data/camera/barcode_camera.dart';
import 'package:smart_delivery_organizer/features/scanning/data/camera/label_camera.dart';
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
}
