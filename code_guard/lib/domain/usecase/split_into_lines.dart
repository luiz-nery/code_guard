import '../model/line.dart';

class SplitIntoLines {
  const SplitIntoLines();

  static final RegExp _lineBreak = RegExp(r'\r\n|\r|\n');

  List<Line> call({required String file, required String content}) {
    var text = content;
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }
    if (text.isEmpty) {
      return <Line>[];
    }

    final parts = text.split(_lineBreak);
    // A trailing line break ends the last line; it does not start a new one.
    if (parts.last.isEmpty) {
      parts.removeLast();
    }

    return List<Line>.unmodifiable([
      for (var i = 0; i < parts.length; i++)
        Line(file: file, number: i + 1, text: parts[i]),
    ]);
  }
}
