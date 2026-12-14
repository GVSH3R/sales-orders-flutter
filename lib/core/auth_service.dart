import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'api_config.dart';
import 'models.dart';
import 'token_storage.dart';

String? normalizeToken(String? raw) {
  final trimmed = raw?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

bool isJwtExpired(String token, {DateTime? now}) {
  final parts = token.split('.');
  if (parts.length != 3) {
    return false;
  }
  try {
    final normalized = base64Url.normalize(parts[1]);
    final decoded = utf8.decode(base64Url.decode(normalized));
    final payload = jsonDecode(decoded);
    if (payload is Map<String, dynamic> && payload['exp'] is num) {
      final expSeconds = (payload['exp'] as num).toInt();
      final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
      return expSeconds * 1000 <= nowMs;
    }
    return false;
  } catch (_) {
    return false;
  }
}

class AuthState {
  const AuthState({
    required this.initialized,
    this.token,
  });

  final bool initialized;
  final String? token;

  bool get isLoggedIn => token != null && !isJwtExpired(token!);
}

/// Dev-only token flow: authenticates against `/api/auth/token` and persists the JWT in
/// platform secure storage (`flutter_secure_storage`). In production, replace this with an
/// OIDC Authorization Code + PKCE flow and disable the backend's dev token endpoint.
class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState(initialized: false);

  TokenStorage get _storage => ref.read(tokenStorageProvider);

  Future<void> restoreSession() async {
    final stored = normalizeToken(await _storage.read());
    if (stored == null || isJwtExpired(stored)) {
      if (stored != null) {
        await _storage.write(null);
      }
      state = const AuthState(initialized: true);
      return;
    }
    state = AuthState(initialized: true, token: stored);
  }

  Future<void> login(String username, {Dio? httpClient}) async {
    final baseUrl = ref.read(apiBaseUrlProvider).replaceAll(RegExp(r'/+$'), '');
    final client = httpClient ??
        Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 15),
            headers: const {'Accept': 'application/json'},
          ),
        );
    final response = await client.post<Map<String, dynamic>>(
      '/api/auth/token',
      data: {'username': username.trim()},
    );
    final data = response.data;
    final tokenResponse = data == null
        ? const TokenResponse(tokenType: 'Bearer', accessToken: '', expiresInSeconds: 0)
        : TokenResponse.fromJson(data);
    final token = normalizeToken(tokenResponse.accessToken);
    if (token == null) {
      throw StateError('The authentication server returned an empty token.');
    }
    await _storage.write(token);
    state = AuthState(initialized: true, token: token);
  }

  Future<void> logout() async {
    await _storage.write(null);
    state = const AuthState(initialized: true);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
