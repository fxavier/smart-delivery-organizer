import 'package:equatable/equatable.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/scan_draft.dart';

/// A validated tracking number and how it was read ([format] is the barcode
/// format name, null for manual entry).
class TrackingRead extends Equatable {
  const TrackingRead(this.trackingNumber, [this.format]);
  final String trackingNumber;
  final String? format;

  @override
  List<Object?> get props => [trackingNumber, format];
}

sealed class ScannerState extends Equatable {
  const ScannerState();

  /// The parcel currently in the workflow (never a duplicate), if any. The
  /// tracking number lives only in the states, so a photo/OCR state without
  /// one cannot be written.
  TrackingRead? get pending => null;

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

/// A tracking number was read (or typed); the scanner is paused. When
/// [isDuplicate] the courier cannot proceed with it.
final class ScannerBarcodeDetected extends ScannerState {
  const ScannerBarcodeDetected(this.read, {required this.isDuplicate});
  final TrackingRead read;
  final bool isDuplicate;

  @override
  TrackingRead? get pending => isDuplicate ? null : read;

  @override
  List<Object?> get props => [read, isDuplicate];
}

/// In flight: barcode camera stopping, label camera initialising.
final class ScannerOpeningLabelCamera extends ScannerState {
  const ScannerOpeningLabelCamera(this.read);
  final TrackingRead read;

  @override
  TrackingRead get pending => read;

  @override
  List<Object?> get props => [read];
}

/// Label camera open, waiting for the courier to take the photo.
final class ScannerCapturingLabel extends ScannerState {
  const ScannerCapturingLabel(this.read);
  final TrackingRead read;

  @override
  TrackingRead get pending => read;

  @override
  List<Object?> get props => [read];
}

/// In flight: taking the photo and releasing the label camera.
final class ScannerCapturingPhoto extends ScannerState {
  const ScannerCapturingPhoto(this.read);
  final TrackingRead read;

  @override
  TrackingRead get pending => read;

  @override
  List<Object?> get props => [read];
}

final class ScannerProcessingOcr extends ScannerState {
  const ScannerProcessingOcr(this.read);
  final TrackingRead read;

  @override
  TrackingRead get pending => read;

  @override
  List<Object?> get props => [read];
}

final class ScannerCompleted extends ScannerState {
  const ScannerCompleted(this.draft);
  final ScanDraft draft;

  @override
  List<Object?> get props => [draft];
}

/// [recoverable]: retrying may succeed without leaving the app. [read]: a
/// tracking number is still held, so the courier can retry the photo or
/// continue without one.
final class ScannerFailure extends ScannerState {
  const ScannerFailure(this.error, {required this.recoverable, this.read});

  final AppException error;
  final bool recoverable;
  final TrackingRead? read;

  @override
  TrackingRead? get pending => read;

  @override
  List<Object?> get props => [error, recoverable, read];
}
