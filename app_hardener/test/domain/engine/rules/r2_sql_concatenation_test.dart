import 'package:app_hardener/domain/engine/rules/r2_sql_concatenation.dart';
import 'package:app_hardener/domain/model/finding.dart';
import 'package:app_hardener/domain/model/line.dart';
import 'package:app_hardener/domain/model/severity.dart';
import 'package:flutter_test/flutter_test.dart';

const _reDosBudget = Duration(milliseconds: 500);

const _rule = SqlConcatenationRule();

List<Finding> analyze(String text) {
  return _rule.analyze(Line(file: 'lib/users.dart', number: 12, text: text));
}

void expectFlagged(List<String> lines) {
  for (final line in lines) {
    expect(analyze(line), hasLength(1), reason: line);
  }
}

void expectNotFlagged(List<String> lines) {
  for (final line in lines) {
    expect(analyze(line), isEmpty, reason: line);
  }
}

void main() {
  test('has R2 metadata with high severity', () {
    expect(_rule.id, 'R2');
    expect(_rule.title, 'SQL montado por concatenação');
    expect(_rule.severity, Severity.high);
    expect(_rule.cwe, 'CWE-89');
    expect(_rule.owasp, 'OWASP A03:2021');
    expect(
      _rule.description,
      'Consulta SQL montada juntando texto com variáveis. Se a variável vier '
      'do usuário, ele pode alterar a consulta e ler, modificar ou apagar '
      'dados (SQL injection).',
    );
    expect(
      _rule.recommendation,
      'Use consulta parametrizada (prepared statement): deixe `?` ou `:nome` '
      'no SQL e passe os valores separadamente. Nunca monte SQL com `+` ou '
      'interpolação.',
    );
  });

  group('issue examples', () {
    test('flags concatenation and interpolation', () {
      expectFlagged(<String>[
        'db.rawQuery("SELECT * FROM users WHERE id = " + id);',
        'db.rawQuery("SELECT * FROM users WHERE name = \'\$name\'");',
        'cursor.execute(f"DELETE FROM posts WHERE id = {post_id}")',
        'query = "UPDATE users SET role = \'%s\'" % role',
      ]);
    });

    test('ignores parameterized queries and plain text', () {
      expectNotFlagged(<String>[
        'db.rawQuery("SELECT * FROM users WHERE id = ?", [id]);',
        'pool.query("SELECT * FROM users WHERE id = \$1", [id]);',
        'print("Select an option: " + option);',
        'final sql = "SELECT * FROM users";',
      ]);
    });
  });

  test('reports the line as is, with nothing masked', () {
    const text = 'db.rawQuery("SELECT * FROM users WHERE id = " + id);';

    final finding = analyze(text).single;

    expect(finding.rule, same(_rule));
    expect(finding.file, 'lib/users.dart');
    expect(finding.line, 12);
    expect(finding.maskedSnippet, text);
  });

  test('flags each SQL structure in any letter case', () {
    expectFlagged(<String>[
      'q = "select name from users where id = " + id',
      'q = "INSERT INTO logs (msg) VALUES (\'" + msg + "\')"',
      'q = "Update users Set name = \'" + name + "\'"',
      'q = "delete from sessions where token = \'" + token + "\'"',
    ]);
  });

  test('flags a variable on either side of the plus sign', () {
    expectFlagged(<String>[
      'q = prefix + "SELECT * FROM users"',
      'q = "SELECT " + columns + " FROM users"',
      "q = 'SELECT * FROM users WHERE id = ' + id",
      'q = "SELECT * FROM users WHERE name = \'" + name + "\'"',
      'const q = `SELECT * FROM users WHERE id = ` + req.params.id;',
    ]);
  });

  test('flags a variable joined to a chain of literals', () {
    expectFlagged(<String>[
      'q = "SELECT * " + "FROM users WHERE id = " + id',
      'q = "SELECT * FROM users " + "WHERE name = \'" + name + "\'"',
    ]);
  });

  test('flags interpolation in Dart, Kotlin and JavaScript', () {
    expectFlagged(<String>[
      'db.rawQuery("SELECT * FROM users WHERE id = \${user.id}");',
      'val q = "DELETE FROM posts WHERE id = \$postId"',
      'db.query(`SELECT * FROM users WHERE id = \${req.query.id}`);',
      "db.rawQuery('''SELECT * FROM users WHERE id = \$id''');",
    ]);
  });

  test('flags Python f-strings and string formatting', () {
    expectFlagged(<String>[
      'cursor.execute(F"SELECT * FROM users WHERE id = {user_id}")',
      'cursor.execute(rf"SELECT * FROM users WHERE id = {user_id}")',
      'cursor.execute("SELECT * FROM users WHERE id = %d" % user_id)',
      'cursor.execute("SELECT * FROM users WHERE id = {}".format(user_id))',
      'val q = "SELECT * FROM users WHERE id = %s".format(id)',
    ]);
  });

  test('ignores placeholders and constant literals', () {
    expectNotFlagged(<String>[
      'db.query("SELECT * FROM users WHERE id = :id", {"id": id});',
      'cursor.execute("SELECT * FROM users WHERE id = %s", (user_id,))',
      'q = "SELECT * FROM users " + "WHERE id = ?"',
      'q = f"SELECT * FROM users WHERE tag = \'{{literal}}\'"',
      "db.rawQuery(r'SELECT * FROM users WHERE name = \$name');",
      'sql += " WHERE id = " + id',
    ]);
  });

  test('ignores text that only mentions SQL words', () {
    expectNotFlagged(<String>[
      'label = "Delete the item? " + name',
      'log("Updated " + count + " rows")',
      'title = "Insert coin, \$player"',
      'final selection = selectedFrom + " items";',
      '// SELECT * FROM users WHERE id = + id',
    ]);
  });

  test('ignores a join that continues on another line', () {
    expectNotFlagged(<String>[
      'q = "SELECT * FROM users WHERE id = " +',
      '+ "SELECT * FROM users WHERE id = "',
    ]);
  });

  test('finishes quickly on very long lines', () {
    final lines = <String>[
      'a' * 100000,
      '"' * 100000,
      "'" * 100000,
      'select ' * 14286,
      '"select ' * 12500,
      'insert ' * 14286,
      '\$' * 100000,
      '"SELECT * FROM t" + ' * 5000,
      '"${'select ' * 14285}" + x',
    ];

    for (final line in lines) {
      final stopwatch = Stopwatch()..start();
      analyze(line);
      stopwatch.stop();

      expect(
        stopwatch.elapsed,
        lessThan(_reDosBudget),
        reason: line.substring(0, 20),
      );
    }
  });
}
