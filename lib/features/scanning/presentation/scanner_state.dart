import 'package:equatable/equatable.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/scan_draft.dart';

sealed class ScannerState extends Equatable {
  const ScannerState();

  @override
  List<Object?> get props => [];
}

/// Barcode camera live, waiting for a code. [invalidBarcodeRead]: the last
/// code read was not a tracking number (feedback only; value not kept).
final class ScannerScanning extends ScannerState {
  const ScannerScanning({this.invalidBarcodeRead = false});
  final bool invalidBarcodeRead;

  @override
  List<Object?> get props => [invalidBarcodeRead];
}

/// A tracking number was read (or typed). When [isDuplicate] the courier
/// cannot proceed with it. [format] is null for manual entry.
final class ScannerBarcodeDetected extends ScannerState {
  const ScannerBarcodeDetected({
    required this.trackingNumber,
    this.format,
    required this.isDuplicate,
  });

  final String trackingNumber;
  final String? format;
  final bool isDuplicate;

  @override
  List<Object?> get props => [trackingNumber, format, isDuplicate];
}

/// Label camera open (barcode camera stopped).
final class ScannerCapturingLabel extends ScannerState {
  const ScannerCapturingLabel();
}

final class ScannerProcessingOcr extends ScannerState {
  const ScannerProcessingOcr();
}

final class ScannerCompleted extends ScannerState {
  const ScannerCompleted(this.draft);
  final ScanDraft draft;

  @override
  List<Object?> get props => [draft];
}

/// [recoverable]: retrying may succeed without leaving the app.
/// [pendingTrackingNumber]: a read tracking number is still held, so the
/// courier can continue without a photo.
final class ScannerFailure extends ScannerState {
  const ScannerFailure(
    this.error, {
    required this.recoverable,
    this.pendingTrackingNumber,
  });

  final AppException error;
  final bool recoverable;
  final String? pendingTrackingNumber;

  @override
  List<Object?> get props => [error, recoverable, pendingTrackingNumber];
}
