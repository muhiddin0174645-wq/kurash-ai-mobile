import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app_config.dart';

class ServerConfig {
  const ServerConfig({
    required this.baseUrl,
    required this.apiKey,
  });

  final String baseUrl;
  final String apiKey;

  bool get isConfigured =>
      baseUrl.trim().isNotEmpty && baseUrl.trim() != 'https://api.example.com';
}

class ServerConfigStore {
  ServerConfigStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _kBaseUrl = 'kurash_api_base_url';
  static const _kApiKey = 'kurash_api_key';

  final FlutterSecureStorage _storage;

  static String normalizeUrl(String raw) {
    var trimmed = raw.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static String? validateUrl(String raw, {bool? requireHttps}) {
    final url = normalizeUrl(raw);
    if (url.isEmpty) return 'Server manzilini kiriting.';
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'To‘g‘ri URL kiriting (masalan: https://api.domain.uz).';
    }
    final mustHttps = requireHttps ?? kReleaseMode;
    if (mustHttps && uri.scheme != 'https') {
      return 'Online release rejimda faqat https:// manzil ruxsat etiladi.';
    }
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      return 'URL http:// yoki https:// bilan boshlanishi kerak.';
    }
    return null;
  }

  Future<ServerConfig> load() async {
    final savedUrl = await _storage.read(key: _kBaseUrl);
    final savedKey = await _storage.read(key: _kApiKey);

    final url = normalizeUrl(
      (savedUrl != null && savedUrl.trim().isNotEmpty)
          ? savedUrl
          : AppConfig.apiBaseUrl,
    );
    final key = (savedKey != null && savedKey.trim().isNotEmpty)
        ? savedKey.trim()
        : AppConfig.apiKey;

    return ServerConfig(baseUrl: url, apiKey: key);
  }

  Future<ServerConfig> save({
    required String baseUrl,
    required String apiKey,
    bool? requireHttps,
  }) async {
    final normalized = normalizeUrl(baseUrl);
    final err = validateUrl(normalized, requireHttps: requireHttps);
    if (err != null) {
      throw FormatException(err);
    }
    final cleanKey = apiKey.trim();
    await _storage.write(key: _kBaseUrl, value: normalized);
    await _storage.write(key: _kApiKey, value: cleanKey);
    return ServerConfig(baseUrl: normalized, apiKey: cleanKey);
  }

  Future<void> clearOverrides() async {
    await _storage.delete(key: _kBaseUrl);
    await _storage.delete(key: _kApiKey);
  }
}
