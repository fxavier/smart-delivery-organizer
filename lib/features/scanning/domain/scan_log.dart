import 'package:equatable/equatable.dart';

enum ScanStatus { success, duplicate, barcodeFailed, ocrFailed, cancelled }

class ScanLog extends Equatable {
  const ScanLog({
    required this.id,
    this.trackingNumber,
    required this.scannedAt,
    required this.scanStatus,
    this.errorMessage,
  });

  final String id;
  final String? trackingNumber;
  final DateTime scannedAt;
  final ScanStatus scanStatus;
  final String? errorMessage;

  @override
  List<Object?> get props => [
    id,
    trackingNumber,
    scannedAt,
    scanStatus,
    errorMessage,
  ];
}
