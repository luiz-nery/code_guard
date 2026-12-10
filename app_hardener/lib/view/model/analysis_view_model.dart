import 'package:flutter/foundation.dart';

import '../../domain/model/analysis_failure.dart';
import '../../domain/model/analysis_input.dart';
import '../../domain/model/analysis_result.dart';
import '../../domain/model/result.dart';
import '../../domain/usecase/analyze_files.dart';
import '../../domain/usecase/analyze_pull_request.dart';
import '../../domain/usecase/analyze_snippet.dart';
import 'analysis_state.dart';

class AnalysisViewModel extends ChangeNotifier {
  AnalysisViewModel({
    required AnalyzePullRequest analyzePullRequest,
    AnalyzeSnippet? analyzeSnippet,
    AnalyzeFiles? analyzeFiles,
  }) : _analyzePullRequest = analyzePullRequest,
       _analyzeSnippet = analyzeSnippet ?? AnalyzeSnippet(),
       _analyzeFiles = analyzeFiles ?? AnalyzeFiles();

  final AnalyzePullRequest _analyzePullRequest;
  final AnalyzeSnippet _analyzeSnippet;
  final AnalyzeFiles _analyzeFiles;

  AnalysisState _state = const AnalysisLoading(stage: 'Preparando análise...');
  AnalysisInput? _lastInput;
  bool _disposed = false;

  AnalysisState get state => _state;
  AnalysisInput? get lastInput => _lastInput;

  Future<void> analyze(AnalysisInput input) async {
    _lastInput = input;

    switch (input) {
      case PullRequestInput(:final ref):
        _state = const AnalysisLoading(stage: 'Buscando o PR no GitHub...');
        _notify();
        final result = await _analyzePullRequest(
          ref,
          onProgress: (processed, total) {
            _state = AnalysisLoading(
              stage: 'Analisando $total linhas...',
              processed: processed,
              total: total,
            );
            _notify();
          },
        );
        _setPullRequestResult(result);

      case SnippetInput(:final lines):
        await _analyzeLocal(
          () => _analyzeSnippet(lines, onProgress: _setProgress),
        );

      case FilesInput(:final lines):
        await _analyzeLocal(
          () => _analyzeFiles(lines, onProgress: _setProgress),
        );
    }
  }

  Future<void> retry() async {
    final input = _lastInput;
    if (input != null) await analyze(input);
  }

  void _setProgress(int processed, int total) {
    _state = AnalysisLoading(
      stage: 'Analisando $total linhas...',
      processed: processed,
      total: total,
    );
    _notify();
  }

  Future<void> _analyzeLocal(
    Future<AnalysisResult> Function() action,
  ) async {
    _state = const AnalysisLoading(stage: 'Analisando linhas...');
    _notify();
    try {
      final result = await action();
      _setResult(result);
    } on Object {
      _state = const AnalysisError(UnexpectedFailure());
      _notify();
    }
  }

  void _setPullRequestResult(Result<AnalysisResult> result) {
    if (result is Success<AnalysisResult>) {
      _setResult(result.value);
    } else if (result is Failure<AnalysisResult>) {
      _state = AnalysisError(result.failure);
      _notify();
    }
  }

  void _setResult(AnalysisResult result) {
    if (result.findings.isEmpty && !result.allFilesUnanalyzed) {
      _state = AnalysisEmpty(result);
    } else {
      _state = AnalysisSuccess(result);
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
