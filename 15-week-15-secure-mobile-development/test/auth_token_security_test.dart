import 'package:campus_notify/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final repository = AuthRepositoryImpl();
  final opaquePattern = RegExp(r'^[0-9a-f]{64}$');

  test('token login tidak memuat email dan berbentuk opaque', () async {
    final session = await repository.login(
      email: 'uji.sec@example.test',
      password: 'rahasia123',
    );

    expect(opaquePattern.hasMatch(session.access), isTrue);
    expect(opaquePattern.hasMatch(session.refresh), isTrue);
    expect(session.access, isNot(contains('@')));
    expect(session.access, isNot(contains('uji.sec')));
    expect(session.refresh, isNot(contains('@')));
    expect(session.access, isNot(equals(session.refresh)));
  });

  test('dua login berturut-turut menghasilkan token berbeda', () async {
    final first = await repository.login(
      email: 'uji.sec@example.test',
      password: 'rahasia123',
    );
    final second = await repository.login(
      email: 'uji.sec@example.test',
      password: 'rahasia123',
    );

    expect(first.access, isNot(equals(second.access)));
    expect(first.refresh, isNot(equals(second.refresh)));
  });

  test('refresh menghasilkan token opaque baru, bukan pola lama', () async {
    final renewed = await repository.refresh('token-refresh-lama');

    expect(opaquePattern.hasMatch(renewed), isTrue);
    expect(renewed, isNot(startsWith('mock-access-renewed')));
  });
}
