import 'dart:math';

import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';

/// Token buram (opaque) acak: tidak memuat email dan tidak dapat ditebak
/// dari identitas pengguna. Backend nyata akan menggantinya dengan token
/// yang diterbitkan server.
String _opaqueToken() {
  final random = Random.secure();
  final bytes = List<int>.generate(32, (_) => random.nextInt(256));

  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

class AuthRepositoryImpl implements AuthRepository {
  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));

    if (!email.contains('@') || password.length < 6) {
      throw Exception('Email atau kata sandi tidak valid');
    }

    return AuthSession(access: _opaqueToken(), refresh: _opaqueToken());
  }

  @override
  Future<String> refresh(String refreshToken) async {
    await Future.delayed(const Duration(milliseconds: 300));

    if (refreshToken.isEmpty) {
      throw Exception('Refresh token hilang');
    }

    return _opaqueToken();
  }
}
