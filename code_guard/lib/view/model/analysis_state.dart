import '../../domain/model/analysis_failure.dart';
import '../../domain/model/analysis_result.dart';

sealed class AnalysisState {
  const AnalysisState();
}

final class AnalysisLoading extends AnalysisState {
  const AnalysisLoading({
    required this.stage,
    this.processed = 0,
    this.total = 0,
  });

  final String stage;
  final int processed;
  final int total;
}

final class AnalysisSuccess extends AnalysisState {
  const AnalysisSuccess(this.result);

  final AnalysisResult result;
}

final class AnalysisEmpty extends AnalysisState {
  const AnalysisEmpty(this.result);

  final AnalysisResult result;
}

final class AnalysisError extends AnalysisState {
  const AnalysisError(this.failure);

  final AnalysisFailure failure;
}
