import 'scan_log.dart';

abstract interface class ScanLogRepository {
  Future<void> add({
    String? trackingNumber,
    required ScanStatus status,
    String? errorMessage,
  });
}
