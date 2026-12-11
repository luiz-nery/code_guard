import 'package:app_hardener/domain/engine/rules/r3_cleartext_url.dart';
import 'package:app_hardener/domain/model/finding.dart';
import 'package:app_hardener/domain/model/line.dart';
import 'package:app_hardener/domain/model/severity.dart';
import 'package:flutter_test/flutter_test.dart';

const _reDosBudget = Duration(milliseconds: 500);

const _rule = CleartextUrlRule();

List<Finding> analyze(String text) {
  return _rule.analyze(Line(file: 'lib/api.dart', number: 3, text: text));
}

void main() {
  test('has R3 metadata with medium severity', () {
    expect(_rule.id, 'R3');
    expect(_rule.title, 'URL sem TLS');
    expect(_rule.severity, Severity.medium);
    expect(_rule.cwe, 'CWE-319');
    expect(_rule.owasp, 'OWASP A02:2021');
    expect(
      _rule.description,
      'Comunicação sem criptografia. Qualquer pessoa na mesma rede consegue '
      'ler ou alterar os dados trafegados, incluindo senhas e tokens.',
    );
    expect(
      _rule.recommendation,
      'Use `https://`. Se o servidor não suporta TLS, esse é o problema a '
      'corrigir. No Android, mantenha o tráfego em texto claro bloqueado '
      '(`usesCleartextTraffic=false`).',
    );
  });

  group('flags', () {
    for (final text in <String>[
      'final url = "http://api.minhaloja.com/v1";',
      "fetch('http://192.168.0.10:8080/login')",
      r'const base = `http://dados.gov.br/api`;',
      'final url = "HTTP://api.minhaloja.com";',
      r"final url = 'http://$host/api';",
      'final url = r"http://api.minhaloja.com";',
      'final url = "http://admin:senha@api.minhaloja.com";',
      'final url = "http://localhost.minhaloja.com";',
      'final url = "http://example.com.minhaloja.com";',
      'final url = "http://www.apache.org/download";',
      'final url = "http://evil.com\\@localhost";',
    ]) {
      test(text, () {
        final findings = analyze(text);

        expect(findings, hasLength(1));
        final finding = findings.single;
        expect(finding.rule, same(_rule));
        expect(finding.file, 'lib/api.dart');
        expect(finding.line, 3);
        expect(finding.maskedSnippet, text);
      });
    }
  });

  group('ignores', () {
    for (final text in <String>[
      'final url = "https://api.minhaloja.com/v1";',
      'final dev = "http://localhost:3000";',
      'final dev = "http://127.0.0.1:8080/api";',
      'final dev = "http://0.0.0.0:5000";',
      'final emulator = "http://10.0.2.2:8000";',
      'final dev = "http://[::1]:3000";',
      'xmlns:android="http://schemas.android.com/apk/res/android"',
      '<svg xmlns="http://www.w3.org/2000/svg">',
      'xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/"',
      '"http://www.apache.org/licenses/LICENSE-2.0"',
      'final docs = "http://example.com/teste";',
      'final docs = "http://www.example.org";',
      'final docs = "http://api.example.net/v1";',
      '// veja http://site-antigo.com',
      "if (url.startsWith('http://')) {",
      'final plain = "http:/api.minhaloja.com";',
    ]) {
      test(text, () {
        expect(analyze(text), isEmpty);
      });
    }
  });

  test('reports one finding per line even with several URLs', () {
    final findings = analyze(
      'final urls = ["http://a.minhaloja.com", "http://b.minhaloja.com"];',
    );

    expect(findings, hasLength(1));
  });

  test('flags an insecure URL next to an allowed one', () {
    final findings = analyze(
      'final urls = ["http://localhost", "http://api.minhaloja.com"];',
    );

    expect(findings, hasLength(1));
  });

  group('ReDoS', () {
    for (final entry in <String, String>{
      'long line without URL': 'a' * 100000,
      'long URL': '"http://${'a' * 100000}',
      'many quotes and schemes': '"http://' * 12500,
      'long IPv6 host': '"http://[${':' * 100000}',
    }.entries) {
      test('finishes quickly on a ${entry.key}', () {
        final stopwatch = Stopwatch()..start();
        analyze(entry.value);
        stopwatch.stop();

        expect(stopwatch.elapsed, lessThan(_reDosBudget));
      });
    }
  });
}
