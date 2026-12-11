import '../../domain/model/line.dart';

class PatchMapper {
  const PatchMapper();

  static final RegExp _header = RegExp(
    r'^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d*)? @@',
  );

  List<Line> call({required String file, required String? patch}) =>
      map(file: file, patch: patch);

  List<Line> map({required String file, required String? patch}) {
    if (patch == null || patch.isEmpty) return const <Line>[];

    final lines = <Line>[];
    int? newLineNumber;

    for (final rawLine in patch.split('\n')) {
      final line = rawLine.endsWith('\r')
          ? rawLine.substring(0, rawLine.length - 1)
          : rawLine;

      final header = _header.firstMatch(line);
      if (header != null) {
        newLineNumber = int.tryParse(header.group(1)!);
        continue;
      }
      if (newLineNumber == null ||
          line.isEmpty ||
          line.startsWith(r'\ No newline at end of file')) {
        continue;
      }

      final prefix = line[0];
      if (prefix == '+') {
        lines.add(
          Line(file: file, number: newLineNumber, text: line.substring(1)),
        );
        newLineNumber += 1;
      } else if (prefix == ' ') {
        newLineNumber += 1;
      }
    }

    return List<Line>.unmodifiable(lines);
  }
}
