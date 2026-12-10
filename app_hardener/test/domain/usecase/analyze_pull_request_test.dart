import 'package:app_hardener/domain/model/pull_request_ref.dart';
import 'package:app_hardener/domain/model/pull_request_result.dart';
import 'package:app_hardener/domain/model/result.dart';
import 'package:app_hardener/domain/usecase/analyze_pull_request.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_pull_request_repository.dart';

void main() {
  test('fetches the repository with the validated PullRequestRef', () async {
    const ref = PullRequestRef(owner: 'flutter', repo: 'flutter', number: 123);
    const expected = Success(PullRequestResult(lines: [], unanalyzedFiles: []));
    final repository = FakePullRequestRepository(result: expected);
    final analyze = AnalyzePullRequest(repository);

    final result = await analyze(ref);

    expect(repository.requestedRef, ref);
    expect(result, same(expected));
  });
}
