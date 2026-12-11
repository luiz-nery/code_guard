import 'finding.dart';
import 'pull_request_result.dart';
import 'rule.dart';

class AnalysisResult {
  const AnalysisResult({
    required this.sourceTitle,
    required this.sourceUrl,
    required this.findings,
    required this.analyzedFiles,
    required this.unanalyzedFiles,
    required this.appliedRules,
  });

  final String sourceTitle;
  final String? sourceUrl;
  final List<Finding> findings;
  final int analyzedFiles;
  final List<UnanalyzedFile> unanalyzedFiles;
  final List<Rule> appliedRules;

  bool get allFilesUnanalyzed =>
      analyzedFiles == 0 && unanalyzedFiles.isNotEmpty;
}
