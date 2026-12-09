import '../engine/mask_secret.dart';
import 'rule.dart';

class Finding {
  factory Finding({
    required Rule rule,
    required String file,
    required int line,
    required String snippet,
    required Iterable<String> sensitiveValues,
  }) {
    var maskedSnippet = snippet;
    final valuesToMask = sensitiveValues.toList()
      ..sort((left, right) => right.length.compareTo(left.length));

    for (final sensitiveValue in valuesToMask) {
      if (sensitiveValue.isEmpty) {
        throw ArgumentError.value(
          sensitiveValue,
          'sensitiveValues',
          'Sensitive values must not be empty.',
        );
      }

      maskedSnippet = maskedSnippet.replaceAll(
        sensitiveValue,
        maskSecret(sensitiveValue),
      );
    }

    return Finding._(
      rule: rule,
      file: file,
      line: line,
      maskedSnippet: maskedSnippet,
    );
  }

  const Finding._({
    required this.rule,
    required this.file,
    required this.line,
    required this.maskedSnippet,
  });

  final Rule rule;
  final String file;
  final int line;
  final String maskedSnippet;
}
