import 'dart:io';

/// Menghapus berkas sementara tanpa menggagalkan alur pemanggil.
Future<void> deleteFileQuietly(String? path) async {
  if (path == null || path.isEmpty) {
    return;
  }

  try {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  } on FileSystemException {
    // Pembersihan bersifat best-effort; jangan menutupi hasil transkripsi.
  }
}
