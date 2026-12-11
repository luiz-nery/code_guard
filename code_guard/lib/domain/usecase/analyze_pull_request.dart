import '../engine/rule_engine.dart';
import '../engine/rules/r1_hardcoded_secret.dart';
import '../engine/rules/r2_sql_concatenation.dart';
import '../engine/rules/r3_cleartext_url.dart';
import '../model/analysis_result.dart';
import '../model/pull_request_ref.dart';
import '../model/pull_request_result.dart';
import '../model/result.dart';
import '../model/rule.dart';
import '../repository/pull_request_repository.dart';
import 'analyze_lines_in_batches.dart';

class AnalyzePullRequest {
  AnalyzePullRequest(
    this.repository, {
    RuleEngine? engine,
    this._batchAnalyzer = const AnalyzeLinesInBatches(),
  }) : _engine = engine ?? _defaultEngine();

  final PullRequestRepository repository;
  final RuleEngine _engine;
  final AnalyzeLinesInBatches _batchAnalyzer;

  static RuleEngine _defaultEngine() => RuleEngine(const <Rule>[
    HardcodedSecretRule(),
    GenericSecretAssignmentRule(),
    SqlConcatenationRule(),
    CleartextUrlRule(),
  ], onRuleError: (rule, line, error, stackTrace) {});

  Future<Result<PullRequestResult>> call(PullRequestRef ref) =>
      repository.fetch(ref);

  Future<Result<AnalysisResult>> analyzeDetailed(
    PullRequestRef ref, {
    AnalysisProgressCallback? onProgress,
  }) async {
    final fetched = await repository.fetch(ref);
    return switch (fetched) {
      Success(:final value) => Success(
        AnalysisResult(
          sourceTitle: ref.toString(),
          sourceUrl:
              'https://github.com/${ref.owner}/${ref.repo}/pull/${ref.number}',
          findings: await _batchAnalyzer(
            _engine,
            value.lines,
            onProgress: onProgress,
          ),
          analyzedFiles: value.lines.map((line) => line.file).toSet().length,
          unanalyzedFiles: value.unanalyzedFiles,
          appliedRules: _engine.rules,
        ),
      ),
      Failure(:final failure) => Failure<AnalysisResult>(failure),
    };
  }
}
