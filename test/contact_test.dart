import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ramadan_app/app/config.dart';
import 'package:ramadan_app/features/contact/contact_message.dart';
import 'package:ramadan_app/features/contact/contact_outbox.dart';
import 'package:ramadan_app/features/contact/contact_service.dart';

void main() {
  late _MemoryOutbox outbox;
  setUp(() => outbox = _MemoryOutbox());

  final message = ContactMessage(
    id: '7b0f1d9e-2f0a-4c57-9b7e-3a1c5d2e8f10',
    name: 'Sample User',
    email: 'user@example.com',
    message: 'The Isha time looks early.',
    createdAt: DateTime.utc(2027),
  );

  ContactService service(Future<http.Response> Function(http.Request) reply) =>
      ContactService(
        baseUri: Uri.parse('https://api.example.com'),
        client: MockClient(reply),
        outbox: outbox,
        appVersion: '1.0.0',
        platform: 'android',
      );

  test('sends the agreed body and clears the outbox', () async {
    late http.Request sent;
    final result = await service((request) async {
      sent = request;
      return http.Response('{}', 201);
    }).submit(message);
    expect(result, isA<ContactSent>());
    expect(sent.url.path, '/api/v1/contact');
    expect(jsonDecode(sent.body), {
      'clientMessageId': message.id,
      'name': message.name,
      'email': message.email,
      'message': message.message,
      'appVersion': '1.0.0',
      'platform': 'android',
    });
    expect(outbox.messages, isEmpty);
  });

  test('keeps the message offline and delivers it later', () async {
    var online = false;
    final contact = service((_) async {
      if (!online) throw http.ClientException('offline');
      return http.Response('{}', 200);
    });
    expect(await contact.submit(message), isA<ContactQueued>());
    expect(outbox.messages, hasLength(1));
    online = true;
    await contact.flush();
    expect(outbox.messages, isEmpty);
  });

  test('reports the fields the server rejected', () async {
    final result = await service(
      (_) async => http.Response(
        jsonEncode({
          'errors': {
            'email': ['invalid'],
          },
        }),
        422,
      ),
    ).submit(message);
    expect((result as ContactRejected).fields, {ContactField.email});
    expect(outbox.messages, isEmpty);
  });

  test('keeps the message when rate limited', () async {
    final result = await service(
      (_) async => http.Response('', 429),
    ).submit(message);
    expect((result as ContactQueued).rateLimited, isTrue);
    expect(outbox.messages, hasLength(1));
  });

  test('validates like the server', () {
    expect(ContactRules.name('a'), isNotNull);
    expect(ContactRules.name('محمد'), isNull);
    expect(ContactRules.email('user@example'), isNotNull);
    expect(ContactRules.email(' user@example.com '), isNull);
    expect(ContactRules.message('short'), isNotNull);
    expect(ContactRules.message('أ' * 2001), isNotNull);
  });

  test('only HTTPS or a local server is accepted', () {
    expect(AppConfig.parseBaseUrl(''), isNull);
    expect(AppConfig.parseBaseUrl('http://api.example.com'), isNull);
    expect(AppConfig.parseBaseUrl('https://api.example.com'), isNotNull);
    expect(AppConfig.parseBaseUrl('http://10.0.2.2:8000'), isNotNull);
  });
}

class _MemoryOutbox implements ContactOutbox {
  final Map<String, ContactMessage> messages = {};

  @override
  Future<List<ContactMessage>> pending() async => messages.values.toList();

  @override
  Future<void> put(ContactMessage message) async =>
      messages[message.id] = message;

  @override
  Future<void> remove(String id) async => messages.remove(id);
}
