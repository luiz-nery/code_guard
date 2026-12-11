import 'package:http/http.dart' as http;

import '../../domain/model/pull_request_ref.dart';

class GitHubApi {
  const GitHubApi({this.client, this.requestTimeout = timeout});

  static const String host = 'api.github.com';
  static const Duration timeout = Duration(seconds: 15);

  final http.Client? client;
  final Duration requestTimeout;

  Future<http.Response> fetchFiles(PullRequestRef ref) {
    final uri = Uri.https(
      host,
      '/repos/${ref.owner}/${ref.repo}/pulls/${ref.number}/files',
      const {'per_page': '100'},
    );

    final httpClient = client ?? http.Client();
    return httpClient
        .get(
          uri,
          headers: const {
            'Accept': 'application/vnd.github+json',
            'X-GitHub-Api-Version': '2022-11-28',
          },
        )
        .timeout(requestTimeout);
  }

  Future<http.Response> getPullRequestFiles(PullRequestRef ref) =>
      fetchFiles(ref);

  Future<http.Response> fetch(PullRequestRef ref) => fetchFiles(ref);
}
