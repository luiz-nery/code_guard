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
        maskedSnippet: line.text,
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
        maskedSnippet: line.text,
      ),
    ];
  }
}

void main() {
  group('RuleEngine', () {
    test('identifies a finding on the matching line', () {
      final engine = RuleEngine(const <Rule>[DangerRule()]);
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
      final engine = RuleEngine(const <Rule>[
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
      final engine = RuleEngine(const <Rule>[DangerRule()]);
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
      final engine = RuleEngine(const <Rule>[]);

      expect(
        engine.analyze(const <Line>[
          Line(file: 'test.dart', number: 1, text: 'PERIGO'),
        ]),
        isEmpty,
      );
    });

    test('returns an empty list without lines', () {
      final engine = RuleEngine(const <Rule>[DangerRule()]);

      expect(engine.analyze(const <Line>[]), isEmpty);
    });

    test('returns an empty list when no rule finds a problem', () {
      final engine = RuleEngine(const <Rule>[DangerRule()]);

      expect(
        engine.analyze(const <Line>[
          Line(file: 'test.dart', number: 1, text: 'safe'),
        ]),
        isEmpty,
      );
    });

    test('supports multiple rules and findings on the same line', () {
      final engine = RuleEngine(const <Rule>[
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
      final engine = RuleEngine(rules);
      rules.clear();

      expect(
        engine.analyze(const <Line>[
          Line(file: 'test.dart', number: 1, text: 'PERIGO'),
        ]),
        isNotEmpty,
      );
    });
  });
}
