import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/camera/label_camera.dart';

/// [LabelCamera] backed by the camera package. The [CameraController] lives
/// only between [open] and [close]; it is disposed right after capture.
class CameraPackageLabelCamera implements LabelCamera {
  CameraController? _controller;

  @override
  Future<void> open() async {
    await close();
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw const CameraUnavailableException('no camera');
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.veryHigh,
        enableAudio: false,
      );
      _controller = controller;
      await controller.initialize();
    } on CameraException catch (e) {
      await close();
      throw mapCameraException(e);
    }
  }

  @override
  Future<String> capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      throw const CameraUnavailableException('label camera not open');
    }
    try {
      final file = await controller.takePicture();
      return file.path;
    } on CameraException catch (e) {
      throw mapCameraException(e);
    }
  }

  @override
  Future<void> close() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }

  Widget buildPreview(BuildContext context) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const ColoredBox(color: Colors.black);
    }
    return CameraPreview(controller);
  }
}

const _permissionCodes = {
  'CameraAccessDenied',
  'CameraAccessDeniedWithoutPrompt',
  'CameraAccessRestricted',
};

AppException mapCameraException(CameraException e) =>
    _permissionCodes.contains(e.code)
        ? const CameraPermissionDeniedException()
        : CameraUnavailableException('${e.code}: ${e.description}');
