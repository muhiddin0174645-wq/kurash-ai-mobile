import 'package:flutter_test/flutter_test.dart';
import 'package:kurash_ai_mobile/core/config/server_config_store.dart';
import 'package:kurash_ai_mobile/core/utils/formatters.dart';

void main() {
  test('ServerConfigStore normalizes trailing slashes', () {
    expect(
      ServerConfigStore.normalizeUrl('https://api.example.uz///  '),
      'https://api.example.uz',
    );
  });

  test('ServerConfigStore enforces HTTPS when requireHttps is true', () {
    expect(
      ServerConfigStore.validateUrl('http://api.example.uz', requireHttps: true),
      isNotNull,
    );
    expect(
      ServerConfigStore.validateUrl('https://api.example.uz', requireHttps: true),
      isNull,
    );
  });

  test('Formatters output expected strings', () {
    expect(Formatters.duration(75), '01:15');
    expect(Formatters.percent(0.846), '85%');
    expect(Formatters.fileSize(2 * 1024 * 1024), '2.0 MB');
  });
}
