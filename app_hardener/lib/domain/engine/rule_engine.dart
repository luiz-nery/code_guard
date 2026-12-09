import '../model/finding.dart';
import '../model/line.dart';
import '../model/rule.dart';
import '../model/severity.dart';

class RuleEngine {
  RuleEngine(List<Rule> rules) : _rules = List<Rule>.unmodifiable(rules);

  final List<Rule> _rules;

  List<Finding> analyze(List<Line> lines) {
    if (_rules.isEmpty || lines.isEmpty) {
      return <Finding>[];
    }

    final findings = <Finding>[];
    for (final line in lines) {
      for (final rule in _rules) {
        findings.addAll(rule.analyze(line));
      }
    }

    findings.sort(_compareFindings);
    return List<Finding>.unmodifiable(findings);
  }

  int _compareFindings(Finding left, Finding right) {
    final severityComparison = _severityPriority(left.rule.severity)
        .compareTo(_severityPriority(right.rule.severity));
    if (severityComparison != 0) {
      return severityComparison;
    }

    final fileComparison = left.file.compareTo(right.file);
    if (fileComparison != 0) {
      return fileComparison;
    }

    final lineComparison = left.line.compareTo(right.line);
    if (lineComparison != 0) {
      return lineComparison;
    }

    final ruleComparison = left.rule.id.compareTo(right.rule.id);
    if (ruleComparison != 0) {
      return ruleComparison;
    }

    return left.maskedSnippet.compareTo(right.maskedSnippet);
  }

  int _severityPriority(Severity severity) {
    switch (severity) {
      case Severity.high:
        return 0;
      case Severity.medium:
        return 1;
      case Severity.low:
        return 2;
    }
  }
}
