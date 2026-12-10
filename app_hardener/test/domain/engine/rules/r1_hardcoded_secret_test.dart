import 'package:app_hardener/domain/engine/rules/r1_hardcoded_secret.dart';
import 'package:app_hardener/domain/model/finding.dart';
import 'package:app_hardener/domain/model/line.dart';
import 'package:app_hardener/domain/model/rule.dart';
import 'package:app_hardener/domain/model/severity.dart';
import 'package:flutter_test/flutter_test.dart';

const _awsExampleKey = 'AKIAIOSFODNN7EXAMPLE';

const _reDosBudget = Duration(milliseconds: 500);

String fakeBody(int length) {
  const alphabet =
      'aB3dE5gH7jK9mN2pQ4sT6vW8yZ0cF1hJ'
      'xL';
  return List<String>.generate(
    length,
    (index) => alphabet[(index * 7) % alphabet.length],
  ).join();
}

List<Finding> analyze(Rule rule, String text) {
  return rule.analyze(Line(file: 'lib/config.dart', number: 7, text: text));
}

void expectSecretMetadata(Rule rule) {
  expect(rule.title, 'Segredo hardcoded');
  expect(rule.cwe, 'CWE-798');
  expect(rule.owasp, 'OWASP A07:2021');
  expect(
    rule.description,
    'Credencial escrita no código-fonte. Qualquer pessoa com acesso ao '
    'repositório ou ao código publicado consegue usá-la, e ela continua no '
    'histórico do git mesmo depois de apagada.',
  );
  expect(
    rule.recommendation,
    'Revogue a credencial no serviço de origem, gere uma nova e leia-a de fora '
    'do código (variável de ambiente no build ou um backend que guarde o '
    'segredo).',
  );
}

void main() {
  group('HardcodedSecretRule', () {
    const rule = HardcodedSecretRule();

    test('has R1 metadata with high severity', () {
      expect(rule.id, 'R1');
      expect(rule.severity, Severity.high);
      expectSecretMetadata(rule);
    });

    test('flags an AWS access key and masks it', () {
      final findings = analyze(rule, 'const key = "$_awsExampleKey";');

      expect(findings, hasLength(1));
      final finding = findings.single;
      expect(finding.rule.severity, Severity.high);
      expect(finding.file, 'lib/config.dart');
      expect(finding.line, 7);
      expect(finding.maskedSnippet, 'const key = "AK****LE";');
      expect(finding.maskedSnippet, isNot(contains(_awsExampleKey)));
    });

    test('flags classic GitHub tokens', () {
      for (final prefix in <String>['ghp_', 'gho_', 'ghs_', 'ghu_']) {
        final token = '$prefix${fakeBody(36)}';
        final findings = analyze(rule, "final token = '$token';");

        expect(findings, hasLength(1), reason: prefix);
        expect(findings.single.maskedSnippet, isNot(contains(token)));
      }
    });

    test('flags fine-grained GitHub tokens', () {
      final token = 'github_pat_${fakeBody(22)}_${fakeBody(30)}';

      expect(analyze(rule, 'GITHUB_TOKEN=$token'), hasLength(1));
    });

    test('flags Stripe live secret keys', () {
      final key = 'sk_live_${fakeBody(24)}';

      expect(analyze(rule, 'stripe.apiKey = "$key"'), hasLength(1));
    });

    test('flags Google API keys', () {
      final key = 'AIza${fakeBody(33)}-_';

      expect(analyze(rule, '<meta name="key" content="$key">'), hasLength(1));
    });

    test('reports a line with several secrets once, masking all', () {
      final token = 'ghp_${fakeBody(36)}';
      final findings = analyze(rule, 'keys("$_awsExampleKey", "$token")');

      expect(findings, hasLength(1));
      expect(findings.single.maskedSnippet, isNot(contains(_awsExampleKey)));
      expect(findings.single.maskedSnippet, isNot(contains(token)));
    });

    test('also masks a generic secret on the same line', () {
      final findings = analyze(
        rule,
        'init(key: "$_awsExampleKey", apiKey: "f3a9c1d7e5b2a8c4")',
      );

      expect(findings, hasLength(1));
      expect(
        findings.single.maskedSnippet,
        isNot(contains('f3a9c1d7e5b2a8c4')),
      );
    });

    test('ignores values that do not fit the known formats', () {
      final lines = <String>[
        'const key = "AKIAIOSFODNN7EXAMPL";',
        'const key = "AKIAIOSFODNN7EXAMPLEX";',
        'const key = "akiaiosfodnn7example";',
        "final token = 'ghp_${fakeBody(35)}';",
        "final token = 'ghx_${fakeBody(36)}';",
        'const key = "sk_test_${fakeBody(24)}";',
        'const key = "sk_live_${fakeBody(23)}";',
        'const key = "AIza${fakeBody(34)}";',
        '// configure sua api_key aqui',
      ];

      for (final line in lines) {
        expect(analyze(rule, line), isEmpty, reason: line);
      }
    });

    test('finishes quickly on a very long line without secrets', () {
      final lines = <String>[
        'a' * 100000,
        'AKIA' * 25000,
        'ghp_' * 25000,
        'github_pat_ ' * 8334,
        'AIza' * 25000,
      ];

      for (final line in lines) {
        final stopwatch = Stopwatch()..start();
        final findings = analyze(rule, line);
        stopwatch.stop();

        expect(findings, isEmpty);
        expect(stopwatch.elapsed, lessThan(_reDosBudget));
      }
    });
  });

  group('GenericSecretAssignmentRule', () {
    const rule = GenericSecretAssignmentRule();

    test('has R1G metadata with medium severity', () {
      expect(rule.id, 'R1G');
      expect(rule.severity, Severity.medium);
      expectSecretMetadata(rule);
    });

    test('flags a string literal assigned to apiKey and masks it', () {
      final findings = analyze(rule, 'final apiKey = "f3a9c1d7e5b2a8c4";');

      expect(findings, hasLength(1));
      expect(findings.single.rule.severity, Severity.medium);
      expect(findings.single.maskedSnippet, 'final apiKey = "f3****c4";');
    });

    test('accepts common names, separators and quotes', () {
      final lines = <String>[
        "const API_KEY = 'f3a9c1d7e5b2a8c4';",
        'api_key: "f3a9c1d7e5b2a8c4"',
        '"apikey": "f3a9c1d7e5b2a8c4",',
        'clientSecret = "f3a9c1d7e5b2a8c4"',
        'SECRET_KEY="f3a9c1d7e5b2a8c4"',
        'githubToken := "f3a9c1d7e5b2a8c4"',
        "'access_key' => 'f3a9c1d7e5b2a8c4',",
        "final accessKey = r'f3a9c1d7e5b2a8c4';",
        'const apiKey = `f3a9c1d7e5b2a8c4`;',
        'awsSecretAccessKey = "wJalrXUtnFEMI/K7MDENG/bPxRfiCYzQ3kLm9P"',
        'refreshToken = "f3a9c1d7e5b2a8c4"',
      ];

      for (final line in lines) {
        expect(analyze(rule, line), hasLength(1), reason: line);
      }
    });

    test('ignores values read from outside the code', () {
      final lines = <String>[
        "final apiKey = String.fromEnvironment('API_KEY');",
        "final token = Platform.environment['GITHUB_TOKEN'];",
        r'final apiKey = "${config.apiKey}";',
        r'final token = "$githubTokenFromEnv";',
        '// configure sua api_key aqui',
      ];

      for (final line in lines) {
        expect(analyze(rule, line), isEmpty, reason: line);
      }
    });

    test('ignores placeholders and short values', () {
      final lines = <String>[
        'apiKey = "YOUR_API_KEY"',
        'token = "<token>"',
        'secret = "xxxxxxxxxxxx"',
        'apiKey = "changeme_please"',
        'token = "changeme12345"',
        'apiKey = "example-api-key"',
        'apiKey = "************"',
        'apiKey = ""',
        'apiKey = "short"',
      ];

      for (final line in lines) {
        expect(analyze(rule, line), isEmpty, reason: line);
      }
    });

    test('ignores comparisons and values with spaces', () {
      final lines = <String>[
        'if (token == "f3a9c1d7e5b2a8c4") {',
        'secret = "this is a sentence"',
      ];

      for (final line in lines) {
        expect(analyze(rule, line), isEmpty, reason: line);
      }
    });

    test('ignores file paths and pagination tokens', () {
      final lines = <String>[
        'secret: "/path/to/secret/file.json"',
        'secret = "./config/secrets.yaml"',
        'token = "~/.config/token"',
        'apiKey = "config/credentials.json"',
        'nextPageToken: "CAoQAAAAAAAAAAAA"',
        'next_page_token = "f3a9c1d7e5b2a8c4"',
      ];

      for (final line in lines) {
        expect(analyze(rule, line), isEmpty, reason: line);
      }
    });

    test('leaves known secret formats to R1', () {
      final token = 'ghp_${fakeBody(36)}';

      expect(analyze(rule, 'final token = "$token";'), isEmpty);
      expect(analyze(rule, 'final apiKey = "$_awsExampleKey";'), isEmpty);
    });

    test('finishes quickly on a very long line without secrets', () {
      final lines = <String>[
        'a' * 100000,
        'token' * 20000,
        'apiKey = "${'a' * 99990}',
        'token="' * 14285,
      ];

      for (final line in lines) {
        final stopwatch = Stopwatch()..start();
        final findings = analyze(rule, line);
        stopwatch.stop();

        expect(findings, isEmpty);
        expect(stopwatch.elapsed, lessThan(_reDosBudget));
      }
    });
  });
}
