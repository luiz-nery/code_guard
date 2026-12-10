import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/model/analysis_failure.dart';
import '../../domain/model/analysis_input.dart';
import '../../domain/model/input_limits.dart';
import '../../domain/model/line.dart';
import '../../domain/model/pull_request_ref.dart';
import '../../domain/model/result.dart';
import '../../domain/model/uploaded_file.dart';
import '../../domain/repository/uploaded_file_repository.dart';
import '../../domain/usecase/split_into_lines.dart';
import '../../domain/usecase/validate_pull_request_link.dart';

enum InputMode { pullRequest, snippet, files }

class InputViewModel extends ChangeNotifier {
  InputViewModel({
    required UploadedFileRepository uploadedFileRepository,
    ValidatePullRequestLink validatePullRequestLink =
        const ValidatePullRequestLink(),
    SplitIntoLines splitIntoLines = const SplitIntoLines(),
  }) : _repository = uploadedFileRepository,
       _validate = validatePullRequestLink,
       _split = splitIntoLines;

  static const String defaultSnippetFileName = 'trecho';

  final UploadedFileRepository _repository;
  final ValidatePullRequestLink _validate;
  final SplitIntoLines _split;

  bool _disposed = false;

  InputMode _mode = InputMode.pullRequest;
  InputMode get mode => _mode;

  String _link = '';
  Result<PullRequestRef> _linkResult = const Failure(InvalidLink());

  String _snippet = '';
  String _snippetFileName = '';
  int _snippetBytes = 0;

  List<UploadedFile> _files = const [];
  bool _isPicking = false;
  bool _pickFailed = false;

  PullRequestRef? get pullRequestRef => switch (_linkResult) {
    Success(:final value) => value,
    Failure() => null,
  };

  /// The error only shows once the user has typed something.
  bool get showLinkError => _link.trim().isNotEmpty && pullRequestRef == null;

  int get snippetBytes => _snippetBytes;
  bool get snippetTooLarge => _snippetBytes > InputLimits.maxSnippetBytes;
  String get snippetFileName => _snippetFileName.trim().isEmpty
      ? defaultSnippetFileName
      : _snippetFileName.trim();

  List<UploadedFile> get files => _files;
  bool get isPicking => _isPicking;
  bool get pickFailed => _pickFailed;

  Iterable<AcceptedFile> get _acceptedFiles => _files.whereType<AcceptedFile>();
  int get acceptedFileCount => _acceptedFiles.length;
  int get totalFileBytes =>
      _acceptedFiles.fold(0, (sum, file) => sum + file.sizeInBytes);
  bool get tooManyFiles => acceptedFileCount > InputLimits.maxFiles;
  bool get filesTooLarge => totalFileBytes > InputLimits.maxTotalFileBytes;

  bool get canAnalyze => switch (_mode) {
    InputMode.pullRequest => pullRequestRef != null,
    InputMode.snippet => _snippet.trim().isNotEmpty && !snippetTooLarge,
    InputMode.files =>
      acceptedFileCount > 0 && !tooManyFiles && !filesTooLarge && !_isPicking,
  };

  void selectMode(InputMode mode) {
    if (mode == _mode) return;
    _mode = mode;
    _notify();
  }

  void updateLink(String text) {
    _link = text;
    _linkResult = _validate(text);
    _notify();
  }

  void updateSnippet(String text) {
    _snippet = text;
    _snippetBytes = utf8.encode(text).length;
    _notify();
  }

  void updateSnippetFileName(String name) {
    _snippetFileName = name;
    _notify();
  }

  Future<void> pickFiles() async {
    if (_isPicking) return;
    _isPicking = true;
    _pickFailed = false;
    _notify();

    try {
      final picked = await _repository.pickFiles();
      // Picking the same file again would duplicate its lines in FilesInput.
      final selected = {for (final file in _files) _identity(file)};
      _files = List.unmodifiable([
        ..._files,
        ...picked.where((file) => selected.add(_identity(file))),
      ]);
    } on Object {
      _pickFailed = true;
    } finally {
      _isPicking = false;
      _notify();
    }
  }

  (String, int) _identity(UploadedFile file) => (file.name, file.sizeInBytes);

  void removeFileAt(int index) {
    _files = List.unmodifiable([..._files]..removeAt(index));
    _notify();
  }

  /// Returns null while [canAnalyze] is false.
  AnalysisInput? buildInput() {
    if (!canAnalyze) return null;
    return switch (_mode) {
      InputMode.pullRequest => PullRequestInput(pullRequestRef!),
      InputMode.snippet => SnippetInput(
        _split(file: snippetFileName, content: _snippet),
      ),
      InputMode.files => FilesInput(
        List<Line>.unmodifiable([
          for (final file in _acceptedFiles)
            ..._split(file: file.name, content: file.content),
        ]),
      ),
    };
  }

  // pickFiles awaits the browser dialog; the screen may be gone by the time it
  // returns, and notifying a disposed ChangeNotifier throws.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
