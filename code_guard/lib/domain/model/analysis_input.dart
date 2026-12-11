import 'line.dart';
import 'pull_request_ref.dart';
import 'pull_request_result.dart';

/// What the input screen hands over when the user taps "Analisar".
sealed class AnalysisInput {
  const AnalysisInput();
}

final class PullRequestInput extends AnalysisInput {
  const PullRequestInput(
    this.ref, {
    this.lines = const <Line>[],
    this.unanalyzedFiles = const <UnanalyzedFile>[],
  });

  final PullRequestRef ref;
  final List<Line> lines;
  final List<UnanalyzedFile> unanalyzedFiles;
}

final class SnippetInput extends AnalysisInput {
  const SnippetInput(this.lines);

  final List<Line> lines;
}

final class FilesInput extends AnalysisInput {
  const FilesInput(this.lines);

  final List<Line> lines;
}
