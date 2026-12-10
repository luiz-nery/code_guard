import 'package:app_hardener/domain/usecase/split_into_lines.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const split = SplitIntoLines();

  List<String> texts(String content) =>
      split(file: 'f', content: content).map((line) => line.text).toList();

  test('numbers lines from 1 and keeps the file name', () {
    final lines = split(file: 'main.dart', content: 'a\nb');

    expect(lines.map((line) => line.number), [1, 2]);
    expect(lines.map((line) => line.file), ['main.dart', 'main.dart']);
  });

  test('handles LF, CRLF and CR line breaks', () {
    expect(texts('a\r\nb\rc\nd'), ['a', 'b', 'c', 'd']);
  });

  test('a trailing line break does not create an extra line', () {
    expect(texts('a\nb\n'), ['a', 'b']);
  });

  test('keeps blank lines in the middle so numbers match the editor', () {
    expect(texts('a\n\nb'), ['a', '', 'b']);
  });

  test('strips a UTF-8 BOM', () {
    expect(texts('\uFEFFa'), ['a']);
  });

  test('empty content has no lines', () {
    expect(texts(''), isEmpty);
  });
}
