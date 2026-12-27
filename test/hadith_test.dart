import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ramadan_app/features/content/domain/content_parser.dart';
import 'package:ramadan_app/features/hadith/hadith.dart';

void main() {
  final file = File('assets/seed/hadiths.json');

  test('hadith text is exactly what the importer wrote', () {
    // HadeethEnc forbids any change to its text. Only update this hash after
    // running tool/import_hadeethenc.py on a newer published file.
    expect(sha256.convert(file.readAsBytesSync()).toString(), 
      'ad0e1ea0283379f66aeec4d62885acab483f470b9fd6bb9a4d355e855d5f366b',
    );
  });

  test('every linked dua has its hadith', () {
    final hadiths = parseHadiths(file.readAsStringSync());
    final items = ContentParser.adhkar(
      File('assets/seed/adhkar.json').readAsStringSync(),
      requireReview: false,
    ).items;
    final linked = [
      for (final item in items)
        if (item.hadithId case final id?) id,
    ];

    expect(linked, hasLength(12));
    expect(hadiths.keys, unorderedEquals(linked.toSet()));
  });

  test('a hadith without its explanation is rejected', () {
    expect(
      () => parseHadiths('{"items":[{"id":"1","text":"t"}]}'),
      throwsFormatException,
    );
  });
}
