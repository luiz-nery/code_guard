import '../engine/rule_engine.dart';
import '../engine/rules/r1_hardcoded_secret.dart';
import '../model/analysis_result.dart';
import '../model/pull_request_ref.dart';
import '../model/result.dart';
import '../model/rule.dart';
import '../repository/pull_request_repository.dart';
import 'analyze_lines_in_batches.dart';

class AnalyzePullRequest {
  AnalyzePullRequest({
    required this.repository,
    RuleEngine? engine,
    AnalyzeLinesInBatches batchAnalyzer = const AnalyzeLinesInBatches(),
  }) : _engine = engine ?? _defaultEngine(),
       _batchAnalyzer = batchAnalyzer;

  final PullRequestRepository repository;
  final RuleEngine _engine;
  final AnalyzeLinesInBatches _batchAnalyzer;

  static RuleEngine _defaultEngine() => RuleEngine(
    const <Rule>[HardcodedSecretRule(), GenericSecretAssignmentRule()],
    onRuleError: (rule, line, error, stackTrace) {},
  );

  Future<Result<AnalysisResult>> call(
    PullRequestRef ref, {
    AnalysisProgressCallback? onProgress,
  }) async {
    final fetched = await repository.fetchPullRequest(ref);
    return switch (fetched) {
      Success(:final value) => Success(AnalysisResult(
          sourceTitle: ref.toString(),
          sourceUrl:
              'https://github.com/${ref.owner}/${ref.repo}/pull/${ref.number}',
          findings: await _batchAnalyzer(
            _engine,
            value.lines,
            onProgress: onProgress,
          ),
          analyzedFiles: value.lines
              .map((line) => line.file)
              .toSet()
              .length,
          unanalyzedFiles: value.unanalyzedFiles,
          appliedRules: _engine.rules,
        )),
      Failure(:final failure) => Failure<AnalysisResult>(failure),
    };
  }
}
