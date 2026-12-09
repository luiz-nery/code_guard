import 'package:app_hardener/domain/engine/rule_engine.dart';
import 'package:app_hardener/domain/model/finding.dart';
import 'package:app_hardener/domain/model/line.dart';
import 'package:app_hardener/domain/model/rule.dart';
import 'package:app_hardener/domain/model/severity.dart';
import 'package:flutter_test/flutter_test.dart';

class DangerRule extends Rule {
  const DangerRule({super.severity = Severity.medium})
    : super(
        id: 'TEST',
        title: 'Danger',
        cwe: 'CWE-000',
        owasp: 'OWASP A00:2021',
        description: 'Test danger',
        recommendation: 'Remove the danger',
      );

  @override
  List<Finding> analyze(Line line) {
    if (!line.text.contains('PERIGO')) {
      return <Finding>[];
    }

    return <Finding>[
      Finding(
        rule: this,
        file: line.file,
        line: line.number,
        snippet: line.text,
        sensitiveValues: const <String>['PERIGO'],
      ),
    ];
  }
}

class AnotherDangerRule extends Rule {
  const AnotherDangerRule()
    : super(
        id: 'TEST-2',
        title: 'Another danger',
        severity: Severity.high,
        cwe: 'CWE-001',
        owasp: 'OWASP A00:2021',
        description: 'Another test danger',
        recommendation: 'Remove the other danger',
      );

  @override
  List<Finding> analyze(Line line) {
    if (!line.text.contains('PERIGO')) {
      return <Finding>[];
    }

    return <Finding>[
      Finding(
        rule: this,
        file: line.file,
        line: line.number,
        snippet: line.text,
        sensitiveValues: const <String>['PERIGO'],
      ),
    ];
  }
}

class BrokenRule extends Rule {
  const BrokenRule()
    : super(
        id: 'BROKEN',
        title: 'Broken rule',
        severity: Severity.low,
        cwe: 'CWE-000',
        owasp: 'OWASP A00:2021',
        description: 'Rule that throws during analysis',
        recommendation: 'Fix the rule',
      );

  @override
  List<Finding> analyze(Line line) {
    throw RangeError('Rule failed for line ${line.number}');
  }
}

RuleEngine createEngine(List<Rule> rules, {RuleErrorCallback? onRuleError}) {
  return RuleEngine(rules, onRuleError: onRuleError ?? _failOnRuleError);
}

void _failOnRuleError(
  Rule rule,
  Line line,
  Object error,
  StackTrace stackTrace,
) {
  fail(
    'Unexpected failure from ${rule.id} at ${line.file}:${line.number}: '
    '$error\n$stackTrace',
  );
}

void main() {
  group('RuleEngine', () {
    test('identifies a finding on the matching line', () {
      final engine = createEngine(const <Rule>[DangerRule()]);
      final findings = engine.analyze(const <Line>[
        Line(file: 'lib/main.dart', number: 1, text: 'const value = 1;'),
        Line(file: 'lib/main.dart', number: 2, text: 'PERIGO'),
        Line(file: 'lib/main.dart', number: 3, text: 'return value;'),
      ]);

      expect(findings, hasLength(1));
      expect(findings.single.file, 'lib/main.dart');
      expect(findings.single.line, 2);
    });

    test('orders findings by severity', () {
      final engine = createEngine(const <Rule>[
        DangerRule(severity: Severity.low),
        DangerRule(severity: Severity.medium),
        DangerRule(severity: Severity.high),
      ]);
      final findings = engine.analyze(const <Line>[
        Line(file: 'test.dart', number: 1, text: 'PERIGO'),
      ]);

      expect(
        findings.map((finding) => finding.rule.severity).toList(),
        <Severity>[Severity.high, Severity.medium, Severity.low],
      );
    });

    test('orders findings by file and line', () {
      final engine = createEngine(const <Rule>[DangerRule()]);
      final findings = engine.analyze(const <Line>[
        Line(file: 'lib/z.dart', number: 1, text: 'PERIGO'),
        Line(file: 'lib/a.dart', number: 9, text: 'PERIGO'),
        Line(file: 'lib/a.dart', number: 2, text: 'PERIGO'),
      ]);

      expect(
        findings.map((finding) => '${finding.file}:${finding.line}').toList(),
        <String>['lib/a.dart:2', 'lib/a.dart:9', 'lib/z.dart:1'],
      );
    });

    test('returns an empty list without rules', () {
      final engine = createEngine(const <Rule>[]);

      expect(
        engine.analyze(const <Line>[
          Line(file: 'test.dart', number: 1, text: 'PERIGO'),
        ]),
        isEmpty,
      );
    });

    test('returns an empty list without lines', () {
      final engine = createEngine(const <Rule>[DangerRule()]);

      expect(engine.analyze(const <Line>[]), isEmpty);
    });

    test('returns an empty list when no rule finds a problem', () {
      final engine = createEngine(const <Rule>[DangerRule()]);

      expect(
        engine.analyze(const <Line>[
          Line(file: 'test.dart', number: 1, text: 'safe'),
        ]),
        isEmpty,
      );
    });

    test('supports multiple rules and findings on the same line', () {
      final engine = createEngine(const <Rule>[
        DangerRule(),
        AnotherDangerRule(),
      ]);
      final findings = engine.analyze(const <Line>[
        Line(file: 'test.dart', number: 1, text: 'PERIGO'),
      ]);

      expect(findings, hasLength(2));
      expect(findings.first.rule.severity, Severity.high);
    });

    test('does not allow the caller to mutate the internal rules', () {
      final rules = <Rule>[const DangerRule()];
      final engine = createEngine(rules);
      rules.clear();

      expect(
        engine.analyze(const <Line>[
          Line(file: 'test.dart', number: 1, text: 'PERIGO'),
        ]),
        isNotEmpty,
      );
    });

    test('reports rule errors and continues analyzing other rules', () {
      final reportedFailures = <(Rule, Line, Object, StackTrace)>[];
      final engine = createEngine(
        const <Rule>[BrokenRule(), DangerRule()],
        onRuleError: (rule, line, error, stackTrace) {
          reportedFailures.add((rule, line, error, stackTrace));
        },
      );
      final findings = engine.analyze(const <Line>[
        Line(file: 'lib/main.dart', number: 1, text: 'PERIGO'),
      ]);

      expect(reportedFailures, hasLength(1));
      expect(reportedFailures.single.$1.id, 'BROKEN');
      expect(reportedFailures.single.$2.number, 1);
      expect(reportedFailures.single.$3, isA<RangeError>());
      expect(findings, hasLength(1));
      expect(findings.single.rule.id, 'TEST');
    });

    test('masks sensitive values while preserving snippet context', () {
      final finding = Finding(
        rule: const DangerRule(),
        file: 'lib/main.dart',
        line: 1,
        snippet: "const key = 'pass12345';",
        sensitiveValues: const <String>['pass12345'],
      );

      expect(finding.maskedSnippet, "const key = 'pa****45';");
      expect(finding.maskedSnippet, isNot(contains('pass12345')));
    });

    test('masks longer overlapping sensitive values first', () {
      final finding = Finding(
        rule: const DangerRule(),
        file: 'lib/main.dart',
        line: 1,
        snippet: 'const token = ABCDEFGHIJKLMN;',
        sensitiveValues: const <String>['ABCDEFGH', 'ABCDEFGHIJKLMN'],
      );

      expect(finding.maskedSnippet, 'const token = AB****MN;');
      expect(finding.maskedSnippet, isNot(contains('ABCDEFGHIJKLMN')));
    });
  });
}
