import 'package:app_hardener/domain/model/line.dart';
import 'package:app_hardener/domain/usecase/analyze_snippet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('default rules report SQL built by concatenation as R2', () async {
    final result = await AnalyzeSnippet()(const <Line>[
      Line(
        file: 'trecho',
        number: 3,
        text: 'db.rawQuery("SELECT * FROM users WHERE id = " + id);',
      ),
    ]);

    expect(result.appliedRules.map((rule) => rule.id), contains('R2'));
    expect(result.findings.map((finding) => finding.rule.id), <String>['R2']);
    expect(result.findings.single.line, 3);
  });
}
