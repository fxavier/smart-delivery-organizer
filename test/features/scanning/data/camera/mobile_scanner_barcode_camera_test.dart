import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/scanning/data/camera/mobile_scanner_barcode_camera.dart';

class _MockController extends Mock implements MobileScannerController {}

void main() {
  late _MockController controller;
  late MobileScannerBarcodeCamera camera;
  late Completer<void> platformStart;
  final calls = <String>[];

  setUp(() {
    controller = _MockController();
    camera = MobileScannerBarcodeCamera(controller: controller);
    platformStart = Completer<void>();
    calls.clear();
    when(
      () => controller.value,
    ).thenReturn(const MobileScannerState.uninitialized());
    when(() => controller.start()).thenAnswer((_) {
      calls.add('start');
      return platformStart.future;
    });
    when(() => controller.stop()).thenAnswer((_) async => calls.add('stop'));
  });

  test('stop() while a start is in flight waits for that start', () async {
    final starting = camera.start();
    final stopping = camera.stop();
    await Future<void>.delayed(Duration.zero);
    expect(calls, ['start'], reason: 'stop must not overtake the start');

    platformStart.complete();
    await starting;
    await stopping;
    expect(calls, ['start', 'stop']);
  });

  test('start() while starting returns the same in-flight start', () async {
    final first = camera.start();
    final second = camera.start();
    platformStart.complete();
    await Future.wait([first, second]);

    verify(() => controller.start()).called(1);
  });

  test('a start failure reported on the controller state is thrown', () async {
    when(() => controller.value).thenReturn(
      const MobileScannerState.uninitialized().copyWith(
        error: const MobileScannerException(
          errorCode: MobileScannerErrorCode.permissionDenied,
        ),
      ),
    );
    platformStart.complete();

    await expectLater(
      camera.start(),
      throwsA(isA<CameraPermissionDeniedException>()),
    );
  });

  test('stop() after a failed start still stops', () async {
    when(() => controller.start()).thenThrow(
      const MobileScannerException(
        errorCode: MobileScannerErrorCode.genericError,
      ),
    );
    final starting = camera.start();
    await camera.stop();

    await expectLater(starting, throwsA(isA<CameraUnavailableException>()));
    verify(() => controller.stop()).called(1);
  });
}
