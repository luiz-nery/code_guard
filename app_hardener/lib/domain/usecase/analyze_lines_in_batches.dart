import '../engine/rule_engine.dart';
import '../model/finding.dart';
import '../model/line.dart';
import '../model/severity.dart';

typedef AnalysisProgressCallback = void Function(int processed, int total);

class AnalyzeLinesInBatches {
  const AnalyzeLinesInBatches({this.batchSize = 500});

  final int batchSize;

  Future<List<Finding>> call(
    RuleEngine engine,
    List<Line> lines, {
    AnalysisProgressCallback? onProgress,
  }) async {
    final findings = <Finding>[];
    onProgress?.call(0, lines.length);

    for (var start = 0; start < lines.length; start += batchSize) {
      final end = start + batchSize < lines.length
          ? start + batchSize
          : lines.length;
      findings.addAll(engine.analyze(lines.sublist(start, end)));
      onProgress?.call(end, lines.length);

      // Entrega o controle à interface entre lotes, inclusive no Flutter Web.
      await Future<void>.delayed(Duration.zero);
    }

    findings.sort(_compareFindings);
    return List<Finding>.unmodifiable(findings);
  }

  int _compareFindings(Finding left, Finding right) {
    final severity = _severityPriority(left.rule.severity)
        .compareTo(_severityPriority(right.rule.severity));
    if (severity != 0) return severity;

    final file = left.file.compareTo(right.file);
    if (file != 0) return file;

    final line = left.line.compareTo(right.line);
    if (line != 0) return line;

    final rule = left.rule.id.compareTo(right.rule.id);
    if (rule != 0) return rule;

    return left.maskedSnippet.compareTo(right.maskedSnippet);
  }

  int _severityPriority(Severity severity) => switch (severity) {
    Severity.high => 0,
    Severity.medium => 1,
    Severity.low => 2,
  };
}
