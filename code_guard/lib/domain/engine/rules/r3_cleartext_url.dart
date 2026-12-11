import '../../model/finding.dart';
import '../../model/line.dart';
import '../../model/rule.dart';
import '../../model/severity.dart';

final RegExp _cleartextUrlPattern = RegExp(
  r'''["'`]http://([^"'`\s/?#\\]*)([^"'`\s]*)''',
  caseSensitive: false,
);

const Set<String> _localHosts = <String>{
  'localhost',
  '127.0.0.1',
  '0.0.0.0',
  '10.0.2.2',
  '[::1]',
};

const List<String> _exampleDomains = <String>[
  'example.com',
  'example.org',
  'example.net',
];

const Map<String, String> _identifierUrlPrefixes = <String, String>{
  'www.w3.org': '/',
  'schemas.android.com': '/',
  'schemas.xmlsoap.org': '/',
  'www.apache.org': '/licenses/',
};

String _hostOf(String authority) {
  final hostAndPort = authority.substring(authority.lastIndexOf('@') + 1);
  if (hostAndPort.startsWith('[')) {
    final end = hostAndPort.indexOf(']');
    return end == -1 ? hostAndPort : hostAndPort.substring(0, end + 1);
  }

  final portStart = hostAndPort.indexOf(':');
  return portStart == -1 ? hostAndPort : hostAndPort.substring(0, portStart);
}

bool _isAllowed(String authority, String path) {
  final host = _hostOf(authority).toLowerCase();
  if (host.isEmpty || _localHosts.contains(host)) {
    return true;
  }

  if (_exampleDomains.any(
    (domain) => host == domain || host.endsWith('.$domain'),
  )) {
    return true;
  }

  final identifierPrefix = _identifierUrlPrefixes[host];
  return identifierPrefix != null && '$path/'.startsWith(identifierPrefix);
}

class CleartextUrlRule extends Rule {
  const CleartextUrlRule()
    : super(
        id: 'R3',
        title: 'URL sem TLS',
        severity: Severity.medium,
        cwe: 'CWE-319',
        owasp: 'OWASP A02:2021',
        description:
            'Comunicação sem criptografia. Qualquer pessoa na mesma rede '
            'consegue ler ou alterar os dados trafegados, incluindo senhas e '
            'tokens.',
        recommendation:
            'Use `https://`. Se o servidor não suporta TLS, esse é o problema '
            'a corrigir. No Android, mantenha o tráfego em texto claro '
            'bloqueado (`usesCleartextTraffic=false`).',
      );

  @override
  List<Finding> analyze(Line line) {
    final hasInsecureUrl = _cleartextUrlPattern
        .allMatches(line.text)
        .any((match) => !_isAllowed(match.group(1)!, match.group(2)!));
    if (!hasInsecureUrl) {
      return <Finding>[];
    }

    return <Finding>[
      Finding(
        rule: this,
        file: line.file,
        line: line.number,
        snippet: line.text,
        sensitiveValues: const <String>[],
      ),
    ];
  }
}
