import 'package:app_hardener/data/mapper/patch_mapper.dart';
import 'package:app_hardener/domain/model/line.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mapper = PatchMapper();

  test('extracts the issue example', () {
    const patch = '''
@@ -10,3 +10,4 @@ class Api {
 final url = base;
- final key = "antiga";
+ final key = "nova";
+ final retries = 3;
 void call() {}
''';

    expect(mapper.map(file: 'lib/api.dart', patch: patch), const <Line>[
      Line(file: 'lib/api.dart', number: 11, text: ' final key = "nova";'),
      Line(file: 'lib/api.dart', number: 12, text: ' final retries = 3;'),
    ]);
  });

  test('extracts from multiple blocks and restarts numbering', () {
    const patch = '''
@@ -1 +1 @@
-old
+first
@@ -20,2 +20,3 @@
 context
-removed
+second
+third
\\ No newline at end of file
''';

    expect(mapper.map(file: 'lib/a.dart', patch: patch), const <Line>[
      Line(file: 'lib/a.dart', number: 1, text: 'first'),
      Line(file: 'lib/a.dart', number: 21, text: 'second'),
      Line(file: 'lib/a.dart', number: 22, text: 'third'),
    ]);
  });

  test('empty and invalid patches produce no lines', () {
    expect(mapper.map(file: 'a.dart', patch: null), isEmpty);
    expect(mapper.map(file: 'a.dart', patch: ''), isEmpty);
    expect(mapper.map(file: 'a.dart', patch: 'not a diff'), isEmpty);
  });

  test('preserves special characters and the original prefix content', () {
    const patch = '@@ -5 +5,2 @@\n+const é = "ação";\n+<>& {}';
    expect(mapper.map(file: 'lib/ação.dart', patch: patch), const <Line>[
      Line(file: 'lib/ação.dart', number: 5, text: 'const é = "ação";'),
      Line(file: 'lib/ação.dart', number: 6, text: '<>& {}'),
    ]);
  });

  test('context-only and removed-only blocks produce no lines', () {
    const patch =
        '@@ -1,2 +1,2 @@\n context one\n context two\n'
        '@@ -10,2 +9,0 @@\n-removed one\n-removed two';
    expect(mapper.map(file: 'a.dart', patch: patch), isEmpty);
  });

  test(
    'removed lines before added lines do not advance new-line numbering',
    () {
      const patch = '@@ -10,3 +10,2 @@\n-removed\n context\n+added\n+second';
      expect(mapper.map(file: 'a.dart', patch: patch), const <Line>[
        Line(file: 'a.dart', number: 11, text: 'added'),
        Line(file: 'a.dart', number: 12, text: 'second'),
      ]);
    },
  );

  test('consecutive additions preserve leading spaces and symbols', () {
    const patch = '@@ -2 +2 @@\n+  +++\n+-leading minus\n+  </tag>';
    expect(mapper.map(file: 'special.txt', patch: patch), const <Line>[
      Line(file: 'special.txt', number: 2, text: '  +++'),
      Line(file: 'special.txt', number: 3, text: '-leading minus'),
      Line(file: 'special.txt', number: 4, text: '  </tag>'),
    ]);
  });
}
