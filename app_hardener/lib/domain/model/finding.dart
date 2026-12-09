import 'rule.dart';

class Finding {
  const Finding({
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
