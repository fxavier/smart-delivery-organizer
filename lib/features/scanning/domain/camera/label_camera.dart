/// Still-photo camera for the label. Opened only after the [BarcodeCamera]
/// has been stopped (one camera owner at a time). Implementations throw
/// [AppException] subtypes only.
abstract interface class LabelCamera {
  Future<void> open();

  /// Takes a photo and returns the path of a temporary image file. The
  /// caller owns (and must delete) the file.
  Future<String> capture();

  /// Releases the camera. Safe to call when not open.
  Future<void> close();
}
