import 'package:flutter/foundation.dart';

/// Build-time configuration, passed with `--dart-define`.
abstract final class AppConfig {
  /// Shown in the signature footer.
  static const String developerName = 'Mo.Ghoz';

  /// Shown in the app and on the share card.
  static const String appName = 'رفيق الصلاة';

  /// Origin of the backend, for example `https://api.example.com`.
  /// When empty, content updates and the contact form are switched off.
  static const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static Uri? get apiBaseUri => parseBaseUrl(_apiBaseUrl);

  static const String _previewNow = String.fromEnvironment('PREVIEW_NOW');

  /// A pretend start time for demos, for example `2027-02-12T14:00:00`.
  /// Always null in release builds.
  static DateTime? get previewNow =>
      kReleaseMode ? null : DateTime.tryParse(_previewNow);

  /// Accepts HTTPS only, except for a local development server.
  static Uri? parseBaseUrl(String value) {
    if (value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return null;
    const localHosts = {'localhost', '127.0.0.1', '10.0.2.2'};
    final isLocal = uri.scheme == 'http' && localHosts.contains(uri.host);
    return uri.scheme == 'https' || isLocal ? uri : null;
  }
}
