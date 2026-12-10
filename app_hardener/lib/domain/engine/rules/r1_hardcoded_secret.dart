import '../../model/finding.dart';
import '../../model/line.dart';
import '../../model/rule.dart';
import '../../model/severity.dart';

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

final List<RegExp> _knownSecretPatterns = <RegExp>[
  RegExp(r'(?<![0-9A-Za-z])AKIA[0-9A-Z]{16}(?![0-9A-Za-z])'),
  RegExp(r'(?<![0-9A-Za-z_])gh[posu]_[0-9A-Za-z]{36}(?![0-9A-Za-z])'),
  RegExp(r'(?<![0-9A-Za-z_])github_pat_[0-9A-Za-z_]{22,}'),
  RegExp(r'(?<![0-9A-Za-z_])sk_live_[0-9A-Za-z]{24,}'),
  RegExp(r'(?<![0-9A-Za-z_-])AIza[0-9A-Za-z_-]{35}(?![0-9A-Za-z_-])'),
];

final RegExp _genericAssignmentPattern = RegExp(
  r'''(?:api_?key|access_?key|secret(?:_?key)?|(?<!page)(?<!page_)token)["'`]?\s*(?:=>|:=|=|:)\s*r?(["'`])([^"'`\s]{12,})\1''',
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
  if (value.contains(RegExp(r'[<>{}$]'))) {
    return true;
  }

  final lowerValue = value.toLowerCase();
  if (_placeholderWords.any(lowerValue.contains)) {
    return true;
  }

  return value.runes.toSet().length <= 3;
}

final RegExp _filePathPattern = RegExp(
  r'^(?:~|\.{1,2})?/|/[^/]*\.[A-Za-z0-9]{1,5}$',
);

bool _isFilePath(String value) => _filePathPattern.hasMatch(value);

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
          !_isFilePath(match.group(2)!) &&
          !_containsKnownSecret(match.group(2)!))
        match.group(2)!,
  };
}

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
