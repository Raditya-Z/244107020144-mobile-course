import 'package:campus_notify/core/safe_logging.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('describeFcmPayload', () {
    test('hanya mengembalikan jumlah field, bukan nilai payload', () {
      final data = {
        'route': '/pengumuman/3',
        'title': 'Pengumuman rahasia',
        'body': 'Nomor 081234567890',
      };

      final result = describeFcmPayload(data);

      expect(result, 'payload_fields=3');
      expect(result, isNot(contains('rahasia')));
      expect(result, isNot(contains('081234567890')));
      expect(result, isNot(contains('/pengumuman/3')));
    });

    test('payload kosong tetap aman untuk dicatat', () {
      expect(describeFcmPayload({}), 'payload_fields=0');
    });
  });
}
