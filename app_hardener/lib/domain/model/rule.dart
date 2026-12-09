import 'finding.dart';
import 'line.dart';
import 'severity.dart';

abstract class Rule {
  const Rule({
    required this.id,
    required this.title,
    required this.severity,
    required this.cwe,
    required this.owasp,
    required this.description,
    required this.recommendation,
  });

  final String id;
  final String title;
  final Severity severity;
  final String cwe;
  final String owasp;
  final String description;
  final String recommendation;

  List<Finding> analyze(Line line);
}
