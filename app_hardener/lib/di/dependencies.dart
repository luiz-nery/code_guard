import '../data/repository/file_picker_uploaded_file_repository.dart';
import '../data/repository/pull_request_repository_impl.dart';
import '../domain/repository/pull_request_repository.dart';
import '../domain/usecase/analyze_files.dart';
import '../domain/usecase/analyze_pull_request.dart';
import '../domain/usecase/analyze_snippet.dart';
import '../domain/usecase/pick_uploaded_files.dart';
import '../domain/usecase/split_into_lines.dart';
import '../domain/usecase/validate_pull_request_link.dart';

class Dependencies {
  const Dependencies({
    this.pickUploadedFiles = const PickUploadedFiles(
      FilePickerUploadedFileRepository(),
    ),
    this.validatePullRequestLink = const ValidatePullRequestLink(),
    this.splitIntoLines = const SplitIntoLines(),
    this.pullRequestRepository = const PullRequestRepositoryImpl(),
    this.analyzePullRequest,
    this.analyzeSnippet,
    this.analyzeFiles,
  });

  final PickUploadedFiles pickUploadedFiles;
  final ValidatePullRequestLink validatePullRequestLink;
  final SplitIntoLines splitIntoLines;
  final PullRequestRepository pullRequestRepository;
  final AnalyzePullRequest? analyzePullRequest;
  final AnalyzeSnippet? analyzeSnippet;
  final AnalyzeFiles? analyzeFiles;

  AnalyzePullRequest get pullRequestAnalyzer =>
      analyzePullRequest ?? AnalyzePullRequest(repository: pullRequestRepository);
}
