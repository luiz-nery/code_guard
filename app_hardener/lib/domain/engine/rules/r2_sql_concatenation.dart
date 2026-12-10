import '../../model/finding.dart';
import '../../model/line.dart';
import '../../model/rule.dart';
import '../../model/severity.dart';

class _Literal {
  _Literal({
    required this.start,
    required this.end,
    required this.content,
    required this.prefix,
  });

  final int start;
  final int end;
  final String content;
  final String prefix;

  bool get isRaw => prefix.contains('r');
  bool get isFString => prefix.contains('f');
}

const Set<String> _literalPrefixes = <String>{
  'r',
  'f',
  'b',
  'u',
  'rf',
  'fr',
  'rb',
  'br',
};

String _prefixBefore(String text, int quoteIndex) {
  var start = quoteIndex;
  while (start > 0 && _isIdentifierChar(text.codeUnitAt(start - 1))) {
    start--;
  }
  final prefix = text.substring(start, quoteIndex).toLowerCase();
  return _literalPrefixes.contains(prefix) ? prefix : '';
}

bool _isIdentifierChar(int codeUnit) {
  return (codeUnit >= 0x30 && codeUnit <= 0x39) ||
      (codeUnit >= 0x41 && codeUnit <= 0x5A) ||
      (codeUnit >= 0x61 && codeUnit <= 0x7A) ||
      codeUnit == 0x5F;
}

List<_Literal> _literalsIn(String text) {
  final literals = <_Literal>[];
  var index = 0;

  while (index < text.length) {
    final quote = text[index];
    if (quote != '"' && quote != "'" && quote != '`') {
      index++;
      continue;
    }

    final prefix = _prefixBefore(text, index);
    final isRaw = prefix.contains('r');
    final delimiter = text.startsWith(quote * 3, index) ? quote * 3 : quote;
    final contentStart = index + delimiter.length;
    final content = StringBuffer();
    var cursor = contentStart;
    var closed = false;

    while (cursor < text.length) {
      if (!isRaw && text[cursor] == r'\' && cursor + 1 < text.length) {
        content.write(text.substring(cursor, cursor + 2));
        cursor += 2;
        continue;
      }
      if (text.startsWith(delimiter, cursor)) {
        closed = true;
        break;
      }
      content.write(text[cursor]);
      cursor++;
    }

    final end = closed ? cursor + delimiter.length : text.length;
    literals.add(
      _Literal(
        start: index - prefix.length,
        end: end,
        content: content.toString(),
        prefix: prefix,
      ),
    );
    index = end;
  }

  return literals;
}

final RegExp _selectKeyword = RegExp(r'\bselect\b', caseSensitive: false);
final RegExp _fromKeyword = RegExp(r'\bfrom\b', caseSensitive: false);
final RegExp _updateKeyword = RegExp(r'\bupdate\b', caseSensitive: false);
final RegExp _setKeyword = RegExp(r'\bset\b', caseSensitive: false);
final RegExp _insertInto = RegExp(r'\binsert\s+into\b', caseSensitive: false);
final RegExp _deleteFrom = RegExp(r'\bdelete\s+from\b', caseSensitive: false);

bool _hasKeywordPair(String text, RegExp first, RegExp second) {
  final firstMatch = first.firstMatch(text);
  return firstMatch != null &&
      second.allMatches(text, firstMatch.end).isNotEmpty;
}

bool _looksLikeSql(String text) {
  return _insertInto.hasMatch(text) ||
      _deleteFrom.hasMatch(text) ||
      _hasKeywordPair(text, _selectKeyword, _fromKeyword) ||
      _hasKeywordPair(text, _updateKeyword, _setKeyword);
}

final RegExp _dollarInterpolation = RegExp(r'\$[A-Za-z_{]');
final RegExp _braceInterpolation = RegExp(r'\{(?!\{)');
final RegExp _percentPlaceholder = RegExp(r'%[sdr]');

bool _interpolates(_Literal literal) {
  if (literal.isFString) {
    return _braceInterpolation.hasMatch(literal.content.replaceAll('{{', ''));
  }
  return !literal.isRaw && _dollarInterpolation.hasMatch(literal.content);
}

bool _isFormatted(_Literal literal, String gapAfter) {
  final next = gapAfter.trimLeft();
  if (next.startsWith('.format(')) {
    return true;
  }
  return next.startsWith('%') &&
      !next.startsWith('%=') &&
      _percentPlaceholder.hasMatch(literal.content);
}

bool _joinsLiterals(String gap) {
  final trimmed = gap.trim();
  return trimmed.startsWith('+') || trimmed.endsWith('+');
}

bool _hasOperandBeforePlus(String gap) {
  final trimmed = gap.trimRight();
  return trimmed.endsWith('+') &&
      !trimmed.endsWith('++') &&
      trimmed.substring(0, trimmed.length - 1).trim().isNotEmpty;
}

bool _hasOperandAfterPlus(String gap) {
  final trimmed = gap.trimLeft();
  return trimmed.startsWith('+') &&
      !trimmed.startsWith('++') &&
      !trimmed.startsWith('+=') &&
      trimmed.substring(1).trim().isNotEmpty;
}

bool _isVulnerable(String text) {
  final literals = _literalsIn(text);
  if (literals.isEmpty) {
    return false;
  }

  String gapBefore(int index) => text.substring(
    index == 0 ? 0 : literals[index - 1].end,
    literals[index].start,
  );
  String gapAfter(int index) => text.substring(
    literals[index].end,
    index + 1 < literals.length ? literals[index + 1].start : text.length,
  );

  var chainStart = 0;
  while (chainStart < literals.length) {
    var chainEnd = chainStart;
    var joinsVariable = chainStart == 0 && _hasOperandBeforePlus(gapBefore(0));
    final sql = StringBuffer();

    while (true) {
      final literal = literals[chainEnd];
      final after = gapAfter(chainEnd);
      sql.write(literal.content);

      if (_interpolates(literal) || _isFormatted(literal, after)) {
        joinsVariable = true;
      }

      final isLast = chainEnd + 1 == literals.length;
      if (isLast) {
        joinsVariable = joinsVariable || _hasOperandAfterPlus(after);
        break;
      }
      if (!_joinsLiterals(after)) {
        break;
      }
      if (after.trim() != '+') {
        joinsVariable = true;
      }
      chainEnd++;
    }

    if (joinsVariable && _looksLikeSql(sql.toString())) {
      return true;
    }
    chainStart = chainEnd + 1;
  }

  return false;
}

class SqlConcatenationRule extends Rule {
  const SqlConcatenationRule()
    : super(
        id: 'R2',
        title: 'SQL montado por concatenação',
        severity: Severity.high,
        cwe: 'CWE-89',
        owasp: 'OWASP A03:2021',
        description:
            'Consulta SQL montada juntando texto com variáveis. Se a variável '
            'vier do usuário, ele pode alterar a consulta e ler, modificar ou '
            'apagar dados (SQL injection).',
        recommendation:
            'Use consulta parametrizada (prepared statement): deixe `?` ou '
            '`:nome` no SQL e passe os valores separadamente. Nunca monte SQL '
            'com `+` ou interpolação.',
      );

  @override
  List<Finding> analyze(Line line) {
    if (!_isVulnerable(line.text)) {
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
