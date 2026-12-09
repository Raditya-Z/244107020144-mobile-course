import 'dart:io';

import 'package:campus_notify/core/file_cleanup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('w15_file_cleanup_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('berkas rekaman sementara benar-benar terhapus', () async {
    final file = File('${tempDir.path}/ai_speech_1.wav');
    await file.writeAsBytes([1, 2, 3, 4]);

    expect(await file.exists(), isTrue);

    await deleteFileQuietly(file.path);

    expect(await file.exists(), isFalse);
  });

  test(
    'path kosong atau berkas yang sudah hilang tidak melempar error',
    () async {
      await deleteFileQuietly(null);
      await deleteFileQuietly('');
      await deleteFileQuietly('${tempDir.path}/tidak_ada.wav');
    },
  );
}
