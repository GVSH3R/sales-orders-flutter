import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sales_orders_flutter/core/auth_service.dart';
import 'package:sales_orders_flutter/core/token_storage.dart';

String _makeJwt(Map<String, Object?> payload) {
  String encode(Map<String, Object?> obj) =>
      base64Url.encode(utf8.encode(jsonEncode(obj))).replaceAll('=', '');
  return '${encode({'alg': 'HS256', 'typ': 'JWT'})}.${encode(payload)}.sig';
}

void main() {
  group('AuthService', () {
    test('isJwtExpired detects expired and active JWTs and ignores opaque tokens', () {
      final now = DateTime.utc(2026, 12, 13, 12);
      final nowSec = now.millisecondsSinceEpoch ~/ 1000;

      expect(isJwtExpired(_makeJwt({'exp': nowSec - 60}), now: now), isTrue);
      expect(isJwtExpired(_makeJwt({'exp': nowSec + 60}), now: now), isFalse);
      expect(isJwtExpired('opaque-token', now: now), isFalse);
    });

    test('restoreSession clears expired JWTs from storage', () async {
      final storage = InMemoryTokenStorage(_makeJwt({'exp': 1}));
      final container = ProviderContainer(
        overrides: [tokenStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).restoreSession();
      final state = container.read(authProvider);

      expect(state.initialized, isTrue);
      expect(state.isLoggedIn, isFalse);
      expect(await storage.read(), isNull);
    });

    test('restoreSession ignores blank tokens and keeps valid ones', () async {
      final blankStorage = InMemoryTokenStorage('   ');
      final blankContainer = ProviderContainer(
        overrides: [tokenStorageProvider.overrideWithValue(blankStorage)],
      );
      addTearDown(blankContainer.dispose);

      await blankContainer.read(authProvider.notifier).restoreSession();
      expect(blankContainer.read(authProvider).isLoggedIn, isFalse);

      final validStorage = InMemoryTokenStorage('valid-token');
      final validContainer = ProviderContainer(
        overrides: [tokenStorageProvider.overrideWithValue(validStorage)],
      );
      addTearDown(validContainer.dispose);

      await validContainer.read(authProvider.notifier).restoreSession();
      expect(validContainer.read(authProvider).isLoggedIn, isTrue);
      expect(validContainer.read(authProvider).token, 'valid-token');
    });
  });
}
