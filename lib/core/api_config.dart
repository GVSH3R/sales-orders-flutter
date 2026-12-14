import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

/// Resolves the API base URL.
///
/// Override at launch with `--dart-define=API_BASE_URL=https://api.example.com`.
/// When omitted, uses `http://10.0.2.2:8080` on Android (emulator host alias)
/// and `http://localhost:8080` on iOS Simulator / macOS.
String resolveDefaultApiBaseUrl({TargetPlatform? platform}) {
  final configured = _configuredBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
  if (configured.isNotEmpty) {
    return configured;
  }
  final resolvedPlatform = platform ?? defaultTargetPlatform;
  if (!kIsWeb && resolvedPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8080';
  }
  return 'http://localhost:8080';
}

final apiBaseUrlProvider = Provider<String>((ref) => resolveDefaultApiBaseUrl());
