import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/content_parser.dart';
import 'content_repository.dart';

/// Downloads newer content. The app keeps working on the last good version
/// whenever any step fails.
class ContentSync {
  ContentSync({
    required this.baseUri,
    required this.client,
    required this.repository,
    required this.now,
    SharedPreferencesAsync? preferences,
  }) : _preferences = preferences ?? SharedPreferencesAsync();

  static const Duration interval = Duration(hours: 6);
  static const Duration _timeout = Duration(seconds: 15);
  static const int _maxBytes = 2 * 1024 * 1024;
  static const String _lastSyncKey = 'content.lastSync';

  final Uri baseUri;
  final http.Client client;
  final ContentRepository repository;
  final DateTime Function() now;
  final SharedPreferencesAsync _preferences;

  /// Returns true when stored content changed and should be reloaded.
  Future<bool> run() async {
    try {
      final time = now().millisecondsSinceEpoch;
      final last = await _preferences.getInt(_lastSyncKey) ?? 0;
      if (time >= last && time - last < interval.inMilliseconds) return false;

      final manifest = ContentParser.manifest(
        utf8.decode(await _get(baseUri.resolve('/content/manifest.json'))),
      );
      final current = await repository.versions();
      final updates = <ContentBundle, ({int version, String payload})>{};
      for (final MapEntry(key: bundle, value: reference)
          in manifest.bundles.entries) {
        if (reference.version <= current[bundle]!) continue;
        updates[bundle] = (
          version: reference.version,
          payload: await _download(bundle, reference),
        );
      }
      await repository.save(bundles: updates, ramadan: manifest.ramadan);
      await _preferences.setInt(_lastSyncKey, time);
      return true;
    } on Exception {
      // Offline, server error or invalid content: try again next time.
      return false;
    }
  }

  Future<String> _download(
    ContentBundle bundle,
    BundleReference reference,
  ) async {
    final uri = baseUri.resolve(reference.url);
    if (uri.scheme != baseUri.scheme ||
        uri.host != baseUri.host ||
        uri.port != baseUri.port) {
      throw const FormatException('Content must come from the same server');
    }
    final bytes = await _get(uri);
    if (sha256.convert(bytes).toString() != reference.sha256) {
      throw FormatException('Hash mismatch: ${bundle.name}');
    }
    final payload = utf8.decode(bytes);
    final version = switch (bundle) {
      ContentBundle.adhkar =>
        ContentParser.adhkar(payload, requireReview: true).version,
      ContentBundle.quiz =>
        ContentParser.quiz(payload, requireReview: true).version,
    };
    if (version != reference.version) {
      throw FormatException('Version mismatch: ${bundle.name}');
    }
    return payload;
  }

  Future<List<int>> _get(Uri uri) async {
    final response = await client.get(uri).timeout(_timeout);
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    if (response.bodyBytes.length > _maxBytes) {
      throw const FormatException('Content file is too large');
    }
    return response.bodyBytes;
  }
}
