import '../engine/rule_engine.dart';
import '../engine/rules/r1_hardcoded_secret.dart';
import '../engine/rules/r2_sql_concatenation.dart';
import '../engine/rules/r3_cleartext_url.dart';
import '../model/analysis_result.dart';
import '../model/line.dart';
import '../model/pull_request_result.dart';
import '../model/rule.dart';
import 'analyze_lines_in_batches.dart';

class AnalyzeFiles {
  AnalyzeFiles({
    RuleEngine? engine,
    this._batchAnalyzer = const AnalyzeLinesInBatches(),
  }) : _engine = engine ?? _defaultEngine();

  final RuleEngine _engine;
  final AnalyzeLinesInBatches _batchAnalyzer;

  static RuleEngine _defaultEngine() => RuleEngine(const <Rule>[
    HardcodedSecretRule(),
    GenericSecretAssignmentRule(),
    SqlConcatenationRule(),
    CleartextUrlRule(),
  ], onRuleError: (rule, line, error, stackTrace) {});

  Future<AnalysisResult> call(
    List<Line> lines, {
    AnalysisProgressCallback? onProgress,
    List<UnanalyzedFile> unanalyzedFiles = const <UnanalyzedFile>[],
  }) async {
    final findings = await _batchAnalyzer(
      _engine,
      lines,
      onProgress: onProgress,
    );
    final files = lines.map((line) => line.file).toSet().length;

    return AnalysisResult(
      sourceTitle:
          '$files arquivo${files == 1 ? '' : 's'} enviado${files == 1 ? '' : 's'}',
      sourceUrl: null,
      findings: findings,
      analyzedFiles: files,
      unanalyzedFiles: List<UnanalyzedFile>.unmodifiable(unanalyzedFiles),
      appliedRules: _engine.rules,
    );
  }
}
