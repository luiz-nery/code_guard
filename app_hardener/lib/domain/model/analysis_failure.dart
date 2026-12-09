sealed class AnalysisFailure {
  const AnalysisFailure();
}

final class InvalidLink extends AnalysisFailure {
  const InvalidLink();
}

final class PullRequestNotFound extends AnalysisFailure {
  const PullRequestNotFound();
}

final class RateLimited extends AnalysisFailure {
  const RateLimited();
}

final class NoConnection extends AnalysisFailure {
  const NoConnection();
}

final class LimitExceeded extends AnalysisFailure {
  const LimitExceeded();
}

final class UnexpectedFailure extends AnalysisFailure {
  const UnexpectedFailure();
}
