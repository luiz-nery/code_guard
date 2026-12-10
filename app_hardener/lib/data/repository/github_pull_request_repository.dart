import 'package:http/http.dart' as http;

import '../../domain/model/pull_request_ref.dart';
import '../../domain/model/pull_request_result.dart';
import '../../domain/model/result.dart';
import '../../domain/repository/pull_request_repository.dart';
import '../remote/github_api.dart';
import 'pull_request_repository_impl.dart';

class GitHubPullRequestRepository implements PullRequestRepository {
  GitHubPullRequestRepository({http.Client? client})
    : _delegate = PullRequestRepositoryImpl(api: GitHubApi(client: client));

  final PullRequestRepositoryImpl _delegate;

  @override
  Future<Result<PullRequestResult>> fetch(PullRequestRef ref) =>
      _delegate.fetch(ref);

  Future<Result<PullRequestResult>> fetchPullRequest(PullRequestRef ref) =>
      fetch(ref);

  @override
  Future<Result<PullRequestResult>> fetchFiles(PullRequestRef ref) =>
      fetch(ref);

  @override
  Future<Result<PullRequestResult>> getFiles(PullRequestRef ref) => fetch(ref);
}
