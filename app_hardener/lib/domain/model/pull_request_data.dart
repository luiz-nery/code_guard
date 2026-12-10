import 'line.dart';
import 'unanalyzed_file.dart';

class PullRequestData {
  const PullRequestData({
    required this.lines,
    this.unanalyzedFiles = const <UnanalyzedFile>[],
  });

  final List<Line> lines;
  final List<UnanalyzedFile> unanalyzedFiles;
}
