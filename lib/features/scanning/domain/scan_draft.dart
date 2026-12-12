import 'package:equatable/equatable.dart';

import 'extraction/extracted_parcel_data.dart';

/// Output of the scanning workflow, input to the confirmation form.
class ScanDraft extends Equatable {
  const ScanDraft({this.trackingNumber, this.barcodeFormat, this.extracted});

  /// Null when the courier skipped the barcode (no tracking number).
  final String? trackingNumber;
  final String? barcodeFormat;

  /// Null when OCR was skipped or failed — the form then starts empty.
  final ExtractedParcelData? extracted;

  @override
  List<Object?> get props => [trackingNumber, barcodeFormat, extracted];
}
