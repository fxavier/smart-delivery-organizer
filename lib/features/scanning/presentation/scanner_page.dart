import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../parcels/domain/parcel_repository.dart';
import '../data/camera/camera_package_label_camera.dart';
import '../data/camera/mobile_scanner_barcode_camera.dart';
import '../data/temp_file.dart';
import '../domain/extraction/parcel_data_extractor.dart';
import '../domain/ocr_service.dart';
import '../domain/scan_log_repository.dart';
import 'scanner_cubit.dart';
import 'scanner_screen.dart';

/// Route entry for `Routes.scanner`: creates the per-screen cameras and the
/// [ScannerCubit]. Closing the cubit (when this page leaves the tree)
/// releases both cameras. Platform glue only — behaviour is tested on the
/// cubit and the screen.
class ScannerPage extends StatefulWidget {
  const ScannerPage({
    super.key,
    required this.ocrService,
    required this.extractor,
    required this.parcelRepository,
    required this.scanLogRepository,
  });

  final OcrService ocrService;
  final ParcelDataExtractor extractor;
  final ParcelRepository parcelRepository;
  final ScanLogRepository scanLogRepository;

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  final _barcodeCamera = MobileScannerBarcodeCamera();
  final _labelCamera = CameraPackageLabelCamera();

  @override
  Widget build(BuildContext context) => BlocProvider(
    create:
        (_) => ScannerCubit(
          barcodeCamera: _barcodeCamera,
          labelCamera: _labelCamera,
          ocrService: widget.ocrService,
          extractor: widget.extractor,
          parcelRepository: widget.parcelRepository,
          scanLogRepository: widget.scanLogRepository,
          deleteFile: deleteTempFile,
        ),
    child: ScannerScreen(
      barcodePreview: _barcodeCamera.buildPreview,
      labelPreview: _labelCamera.buildPreview,
    ),
  );
}
