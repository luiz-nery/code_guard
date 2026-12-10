import '../../model/finding.dart';
import '../../model/line.dart';
import '../../model/rule.dart';
import '../../model/severity.dart';

// R1 and R1G share the finding text: they describe the same weakness and
// differ only in how sure we are that the value is a real credential.
const _title = 'Segredo hardcoded';
const _cwe = 'CWE-798';
const _owasp = 'OWASP A07:2021';
const _description =
    'Credencial escrita no código-fonte. Qualquer pessoa com acesso ao '
    'repositório ou ao código publicado consegue usá-la, e ela continua no '
    'histórico do git mesmo depois de apagada.';
const _recommendation =
    'Revogue a credencial no serviço de origem, gere uma nova e leia-a de fora '
    'do código (variável de ambiente no build ou um backend que guarde o '
    'segredo).';

// ReDoS: every pattern starts with a literal prefix and uses a single,
// non-nested quantifier, so a failed attempt costs at most one pass over the
// characters after the prefix. Dart regexes run on the JavaScript engine in
// the browser, which also backtracks.
final List<RegExp> _knownSecretPatterns = <RegExp>[
  // AWS access key id.
  RegExp(r'(?<![0-9A-Za-z])AKIA[0-9A-Z]{16}(?![0-9A-Za-z])'),
  // GitHub classic tokens (personal, OAuth, server-to-server, user-to-server).
  RegExp(r'(?<![0-9A-Za-z_])gh[posu]_[0-9A-Za-z]{36}(?![0-9A-Za-z])'),
  // GitHub fine-grained personal access token.
  RegExp(r'(?<![0-9A-Za-z_])github_pat_[0-9A-Za-z_]{22,}'),
  // Stripe live secret key.
  RegExp(r'(?<![0-9A-Za-z_])sk_live_[0-9A-Za-z]{24,}'),
  // Google API key.
  RegExp(r'(?<![0-9A-Za-z_-])AIza[0-9A-Za-z_-]{35}(?![0-9A-Za-z_-])'),
];

// A name that suggests a credential, an assignment operator (`=`, `:`, `:=`,
// `=>`) and a quoted literal with no spaces and at least 12 characters.
// Group 1 is the opening quote, so `\1` requires the same closing quote;
// group 2 is the value.
final RegExp _genericAssignmentPattern = RegExp(
  r'''(?:api_?key|access_?key|secret(?:_?key)?|token)["']?\s*(?:=>|:=|=|:)\s*r?(["'])([^"'\s]{12,})\1''',
  caseSensitive: false,
);

const List<String> _placeholderWords = <String>[
  'your',
  'changeme',
  'example',
  'placeholder',
  'dummy',
  'sample',
  'replace',
  'insert',
  'redacted',
];

bool _isPlaceholder(String value) {
  // `<token>`, `{{token}}` and Dart interpolation (`$value`, `${...}`) are not
  // literal credentials.
  if (value.contains(RegExp(r'[<>{}$]'))) {
    return true;
  }

  final lowerValue = value.toLowerCase();
  if (_placeholderWords.any(lowerValue.contains)) {
    return true;
  }

  // `xxxxxxxxxxxx`, `************`, `xxxx-xxxx-xxxx`.
  return value.runes.toSet().length <= 3;
}

bool _containsKnownSecret(String value) {
  return _knownSecretPatterns.any((pattern) => pattern.hasMatch(value));
}

Set<String> _knownSecretsIn(String text) {
  return <String>{
    for (final pattern in _knownSecretPatterns)
      for (final match in pattern.allMatches(text)) match.group(0)!,
  };
}

Set<String> _genericSecretsIn(String text) {
  return <String>{
    for (final match in _genericAssignmentPattern.allMatches(text))
      if (!_isPlaceholder(match.group(2)!) &&
          !_containsKnownSecret(match.group(2)!))
        match.group(2)!,
  };
}

/// Builds at most one finding per rule and line.
///
/// Several secrets on the same line would produce identical masked snippets,
/// so they are reported once. The snippet masks every secret on the line,
/// including those found by the other R1 rule, so no finding shows another
/// credential in clear text.
List<Finding> _findingsFor(Rule rule, Line line, Set<String> reported) {
  if (reported.isEmpty) {
    return <Finding>[];
  }

  final allSecrets = <String>{
    ..._knownSecretsIn(line.text),
    ..._genericSecretsIn(line.text),
  };

  return <Finding>[
    Finding(
      rule: rule,
      file: line.file,
      line: line.number,
      snippet: line.text,
      sensitiveValues: allSecrets,
    ),
  ];
}

/// R1: credentials in a known provider format (AWS, GitHub, Stripe, Google).
///
/// The format alone identifies the credential, so the severity is high.
class HardcodedSecretRule extends Rule {
  const HardcodedSecretRule()
    : super(
        id: 'R1',
        title: _title,
        severity: Severity.high,
        cwe: _cwe,
        owasp: _owasp,
        description: _description,
        recommendation: _recommendation,
      );

  @override
  List<Finding> analyze(Line line) {
    return _findingsFor(this, line, _knownSecretsIn(line.text));
  }
}

/// R1G: a string literal assigned to a name such as `apiKey` or `token`.
///
/// Only the name suggests a credential, so the severity is medium. Values in
/// a known format are left to [HardcodedSecretRule] to avoid duplicates.
class GenericSecretAssignmentRule extends Rule {
  const GenericSecretAssignmentRule()
    : super(
        id: 'R1G',
        title: _title,
        severity: Severity.medium,
        cwe: _cwe,
        owasp: _owasp,
        description: _description,
        recommendation: _recommendation,
      );

  @override
  List<Finding> analyze(Line line) {
    return _findingsFor(this, line, _genericSecretsIn(line.text));
  }
}
