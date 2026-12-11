import 'package:app_hardener/domain/model/analysis_result.dart';
import 'package:app_hardener/domain/model/line.dart';
import 'package:app_hardener/domain/model/pull_request_ref.dart';
import 'package:app_hardener/domain/model/pull_request_result.dart';
import 'package:app_hardener/domain/model/result.dart';
import 'package:app_hardener/domain/usecase/analyze_files.dart';
import 'package:app_hardener/domain/usecase/analyze_pull_request.dart';
import 'package:app_hardener/domain/usecase/analyze_snippet.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_pull_request_repository.dart';

const _lines = <Line>[
  Line(
    file: 'lib/api.dart',
    number: 1,
    text: 'final url = "http://api.minhaloja.com/v1";',
  ),
];

void expectCleartextUrlFinding(AnalysisResult result) {
  expect(result.appliedRules.map((rule) => rule.id), contains('R3'));
  expect(result.findings.map((finding) => finding.rule.id), <String>['R3']);
}

void main() {
  test('AnalyzeSnippet applies R3 by default', () async {
    expectCleartextUrlFinding(await AnalyzeSnippet()(_lines));
  });

  test('AnalyzeFiles applies R3 by default', () async {
    expectCleartextUrlFinding(await AnalyzeFiles()(_lines));
  });

  test('AnalyzePullRequest applies R3 by default', () async {
    final repository = FakePullRequestRepository(
      result: const Success(
        PullRequestResult(lines: _lines, unanalyzedFiles: []),
      ),
    );

    final result = await AnalyzePullRequest(repository).analyzeDetailed(
      const PullRequestRef(owner: 'luiz-nery', repo: 'demo', number: 1),
    );

    expectCleartextUrlFinding((result as Success<AnalysisResult>).value);
  });
}
