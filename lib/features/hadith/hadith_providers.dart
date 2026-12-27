import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hadith.dart';

/// The bundled hadiths, read the first time a screen asks for them.
final hadithsProvider = FutureProvider<Map<String, Hadith>>(
  (ref) async =>
      parseHadiths(await rootBundle.loadString('assets/seed/hadiths.json')),
);
