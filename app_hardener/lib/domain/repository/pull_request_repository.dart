import '../model/analysis_failure.dart';
import '../model/pull_request_data.dart';
import '../model/pull_request_ref.dart';
import '../model/result.dart';

abstract class PullRequestRepository {
  Future<Result<PullRequestData>> fetchPullRequest(PullRequestRef ref);
}
