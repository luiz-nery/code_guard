import '../model/pull_request_ref.dart';
import '../model/pull_request_result.dart';
import '../model/result.dart';
import '../repository/pull_request_repository.dart';

class AnalyzePullRequest {
  const AnalyzePullRequest(this.repository);

  final PullRequestRepository repository;

  Future<Result<PullRequestResult>> call(PullRequestRef ref) =>
      repository.fetch(ref);
}
