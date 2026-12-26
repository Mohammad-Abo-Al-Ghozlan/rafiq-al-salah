import 'dart:convert';

import 'package:http/http.dart' as http;

import 'contact_message.dart';
import 'contact_outbox.dart';

sealed class ContactResult {
  const ContactResult();
}

class ContactSent extends ContactResult {
  const ContactSent();
}

/// Saved on the phone and retried later.
class ContactQueued extends ContactResult {
  const ContactQueued({this.rateLimited = false});
  final bool rateLimited;
}

/// The server refused the content. Nothing is kept.
class ContactRejected extends ContactResult {
  const ContactRejected(this.fields);
  final Set<ContactField> fields;
}

class ContactService {
  ContactService({
    required this.baseUri,
    required this.client,
    required this.outbox,
    required this.appVersion,
    required this.platform,
  });

  static const Duration _timeout = Duration(seconds: 20);

  final Uri? baseUri;
  final http.Client client;
  final ContactOutbox outbox;
  final String appVersion;
  final String platform;

  bool _flushing = false;

  bool get isAvailable => baseUri != null;

  /// Saves first, then sends, so that a crash or lost connection never loses
  /// the message.
  Future<ContactResult> submit(ContactMessage message) async {
    await outbox.put(message);
    return _deliver(message);
  }

  /// Retries messages that could not be sent earlier.
  Future<void> flush() async {
    if (_flushing || !isAvailable) return;
    _flushing = true;
    try {
      for (final message in await outbox.pending()) {
        if (await _deliver(message) is ContactQueued) return;
      }
    } finally {
      _flushing = false;
    }
  }

  Future<ContactResult> _deliver(ContactMessage message) async {
    final base = baseUri;
    if (base == null) return const ContactQueued();
    final http.Response response;
    try {
      response = await client
          .post(
            base.resolve('/api/v1/contact'),
            headers: const {
              'Content-Type': 'application/json; charset=utf-8',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'clientMessageId': message.id,
              'name': message.name,
              'email': message.email,
              'message': message.message,
              'appVersion': appVersion,
              'platform': platform,
            }),
          )
          .timeout(_timeout);
    } on Exception {
      return const ContactQueued();
    }
    switch (response.statusCode) {
      case 200 || 201:
        await outbox.remove(message.id);
        return const ContactSent();
      case 413:
        await outbox.remove(message.id);
        return const ContactRejected({ContactField.message});
      case 422:
        await outbox.remove(message.id);
        return ContactRejected(_invalidFields(response.body));
      case 429:
        return const ContactQueued(rateLimited: true);
      default:
        return const ContactQueued();
    }
  }

  Set<ContactField> _invalidFields(String body) {
    try {
      final json = jsonDecode(body);
      final errors = json is Map ? json['errors'] : null;
      if (errors is Map) {
        return {
          for (final field in ContactField.values)
            if (errors.containsKey(field.name)) field,
        };
      }
    } on FormatException {
      // A proxy may answer with HTML. Treat it as a general rejection.
    }
    return const {};
  }
}
