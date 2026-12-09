import 'package:flutter/foundation.dart';

/// Log aplikasi hanya aktif pada build debug.
///
/// Build release tidak boleh menulis payload, route, atau nilai runtime ke
/// logcat karena `adb logcat` dapat dibaca tanpa root.
void debugLog(String message) {
  if (kDebugMode) {
    debugPrint(message);
  }
}

/// Ringkasan payload notifikasi untuk log: hanya jumlah field, tanpa nilai.
String describeFcmPayload(Map<String, dynamic> data) =>
    'payload_fields=${data.length}';
