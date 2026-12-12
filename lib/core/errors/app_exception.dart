/// Explicit, user-presentable failures. Every subtype carries a pt-PT message.
sealed class AppException implements Exception {
  const AppException();

  /// Message shown to the courier (Portuguese, Portugal).
  String get message;

  @override
  String toString() => '$runtimeType: $message';
}

class CameraPermissionDeniedException extends AppException {
  const CameraPermissionDeniedException();
  @override
  String get message =>
      'Sem acesso à câmara. Autorize a câmara nas definições do telemóvel.';
}

class CameraUnavailableException extends AppException {
  const CameraUnavailableException([this.detail]);
  final String? detail;
  @override
  String get message => 'Não foi possível iniciar a câmara.';
}

class BarcodeNotRecognizedException extends AppException {
  const BarcodeNotRecognizedException();
  @override
  String get message =>
      'Código de barras não reconhecido. Introduza o número de seguimento manualmente.';
}

class OcrFailureException extends AppException {
  const OcrFailureException([this.detail]);
  final String? detail;
  @override
  String get message =>
      'Não foi possível ler o texto da etiqueta. Tente novamente ou preencha os dados manualmente.';
}

class DuplicateTrackingNumberException extends AppException {
  const DuplicateTrackingNumberException(this.trackingNumber);
  final String trackingNumber;
  @override
  String get message => 'A encomenda $trackingNumber já foi registada.';
}

class IncompleteParcelException extends AppException {
  const IncompleteParcelException(this.missingFields);
  final List<String> missingFields;
  @override
  String get message =>
      'Encomenda incompleta. Falta preencher: ${missingFields.join(', ')}.';
}

class NoActiveBatchException extends AppException {
  const NoActiveBatchException();
  @override
  String get message => 'Crie ou selecione um lote de entregas primeiro.';
}

class InvalidStatusChangeException extends AppException {
  const InvalidStatusChangeException();
  @override
  String get message => 'Esta alteração de estado não é permitida.';
}

class NotFoundException extends AppException {
  const NotFoundException(this.what);
  final String what;
  @override
  String get message => 'Registo não encontrado ($what).';
}

class DatabaseException extends AppException {
  const DatabaseException([this.detail]);
  final String? detail;
  @override
  String get message => 'Erro ao guardar os dados no telemóvel.';
}

class ScanInterruptedException extends AppException {
  const ScanInterruptedException();
  @override
  String get message =>
      'A leitura foi interrompida. A encomenda não foi guardada.';
}
