import '../model/pull_request_ref.dart';
import '../model/pull_request_result.dart';
import '../model/result.dart';

abstract interface class PullRequestRepository {
  Future<Result<PullRequestResult>> fetch(PullRequestRef ref);

  Future<Result<PullRequestResult>> fetchFiles(PullRequestRef ref) =>
      fetch(ref);

  Future<Result<PullRequestResult>> getFiles(PullRequestRef ref) => fetch(ref);
}
