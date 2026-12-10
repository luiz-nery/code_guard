import '../data/repository/file_picker_uploaded_file_repository.dart';
import '../domain/repository/uploaded_file_repository.dart';
import '../domain/usecase/split_into_lines.dart';
import '../domain/usecase/validate_pull_request_link.dart';

class Dependencies {
  const Dependencies({
    this.uploadedFileRepository = const FilePickerUploadedFileRepository(),
    this.validatePullRequestLink = const ValidatePullRequestLink(),
    this.splitIntoLines = const SplitIntoLines(),
  });

  final UploadedFileRepository uploadedFileRepository;
  final ValidatePullRequestLink validatePullRequestLink;
  final SplitIntoLines splitIntoLines;
}
