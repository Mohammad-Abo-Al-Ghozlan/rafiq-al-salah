import 'dart:io';

import 'package:ramadan_app/features/content/domain/content_parser.dart';

/// Validates the bundled content.
///
///     dart run tool/check_content.dart            # structure and sources
///     dart run tool/check_content.dart --release  # also reviewer approval
void main(List<String> arguments) {
  final release = arguments.contains('--release');
  final problems = <String>[];

  void check(String file, void Function(String source) validate) {
    try {
      validate(File('assets/seed/$file').readAsStringSync());
      stdout.writeln('ok    $file');
    } on FormatException catch (error) {
      problems.add('$file: ${error.message}');
    } on FileSystemException catch (error) {
      problems.add('$file: ${error.message}');
    }
  }

  check(
    'adhkar.json',
    (source) => ContentParser.adhkar(source, requireReview: release),
  );
  check(
    'quiz.json',
    (source) => ContentParser.quiz(source, requireReview: release),
  );
  check('manifest.json', ContentParser.manifest);

  for (final problem in problems) {
    stderr.writeln('error $problem');
  }
  exitCode = problems.isEmpty ? 0 : 1;
}
