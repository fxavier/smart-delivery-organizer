import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/camera/barcode_camera.dart';
import 'package:smart_delivery_organizer/features/scanning/data/camera/camera_package_label_camera.dart';
import 'package:smart_delivery_organizer/features/scanning/data/camera/mobile_scanner_barcode_camera.dart';

void main() {
  group('mapMobileScannerException', () {
    test('permission denied → CameraPermissionDeniedException', () {
      expect(
        mapMobileScannerException(
          const MobileScannerException(
            errorCode: MobileScannerErrorCode.permissionDenied,
          ),
        ),
        isA<CameraPermissionDeniedException>(),
      );
    });

    test('any other error → CameraUnavailableException', () {
      expect(
        mapMobileScannerException(
          const MobileScannerException(
            errorCode: MobileScannerErrorCode.unsupported,
          ),
        ),
        isA<CameraUnavailableException>(),
      );
    });
  });

  group('mapCameraException', () {
    for (final code in [
      'CameraAccessDenied',
      'CameraAccessDeniedWithoutPrompt',
      'CameraAccessRestricted',
    ]) {
      test('$code → CameraPermissionDeniedException', () {
        expect(
          mapCameraException(CameraException(code, null)),
          isA<CameraPermissionDeniedException>(),
        );
      });
    }

    test('any other code → CameraUnavailableException', () {
      expect(
        mapCameraException(CameraException('cameraNotFound', 'x')),
        isA<CameraUnavailableException>(),
      );
    });
  });

  group('supportedBarcodeFormats', () {
    test('linear and common 2D formats only, no catch-all', () {
      expect(supportedBarcodeFormats, isNot(contains(BarcodeFormat.all)));
      expect(
        supportedBarcodeFormats,
        containsAll([
          BarcodeFormat.code128,
          BarcodeFormat.qrCode,
          BarcodeFormat.dataMatrix,
          BarcodeFormat.pdf417,
        ]),
      );
    });
  });

  group('firstDetectedBarcode', () {
    test('first barcode with a non-empty value, format stored by name', () {
      const capture = BarcodeCapture(
        barcodes: [
          Barcode(rawValue: ''),
          Barcode(rawValue: '05123456789012', format: BarcodeFormat.code128),
        ],
      );

      expect(
        firstDetectedBarcode(capture),
        const DetectedBarcode('05123456789012', 'code128'),
      );
    });

    test('nothing readable → null', () {
      expect(
        firstDetectedBarcode(const BarcodeCapture(barcodes: [Barcode()])),
        isNull,
      );
    });
  });
}
