import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/scanning/data/temp_file.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('sdo_scan_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('deletes an existing temporary image', () async {
    final file = File('${dir.path}/label.jpg')..writeAsBytesSync([1, 2, 3]);

    await deleteTempFile(file.path);

    expect(file.existsSync(), isFalse);
  });

  test('a missing file is not an error', () async {
    await expectLater(deleteTempFile('${dir.path}/missing.jpg'), completes);
  });
}
