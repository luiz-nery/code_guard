import 'line.dart';

class UnanalyzedFile {
  const UnanalyzedFile({required this.filename, required this.reason});

  final String filename;
  final String reason;

  String get file => filename;
  String get name => filename;

  @override
  bool operator ==(Object other) =>
      other is UnanalyzedFile &&
      other.filename == filename &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(filename, reason);
}

class PullRequestResult {
  const PullRequestResult({required this.lines, required this.unanalyzedFiles});

  final List<Line> lines;
  final List<UnanalyzedFile> unanalyzedFiles;

  List<UnanalyzedFile> get excludedFiles => unanalyzedFiles;
}

typedef PullRequestFetchResult = PullRequestResult;
typedef PullRequestData = PullRequestResult;
typedef SkippedPullRequestFile = UnanalyzedFile;
typedef UnanalyzedPullRequestFile = UnanalyzedFile;
