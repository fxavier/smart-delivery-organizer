import 'dart:io';

/// Deletes a temporary label photo. A missing file is already the goal state.
Future<void> deleteTempFile(String path) async {
  try {
    await File(path).delete();
  } on PathNotFoundException {
    // Already gone.
  }
}
