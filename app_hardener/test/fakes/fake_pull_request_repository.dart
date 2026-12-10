import 'dart:async';

import 'package:app_hardener/domain/model/pull_request_ref.dart';
import 'package:app_hardener/domain/model/pull_request_result.dart';
import 'package:app_hardener/domain/model/result.dart';
import 'package:app_hardener/domain/repository/pull_request_repository.dart';

class FakePullRequestRepository implements PullRequestRepository {
  FakePullRequestRepository({this.result});

  Result<PullRequestResult>? result;
  PullRequestRef? requestedRef;
  Completer<Result<PullRequestResult>>? pending;

  @override
  Future<Result<PullRequestResult>> fetch(PullRequestRef ref) {
    requestedRef = ref;
    if (pending != null) return pending!.future;
    return Future.value(
      result ??
          const Success(PullRequestResult(lines: [], unanalyzedFiles: [])),
    );
  }

  @override
  Future<Result<PullRequestResult>> fetchFiles(PullRequestRef ref) =>
      fetch(ref);

  @override
  Future<Result<PullRequestResult>> getFiles(PullRequestRef ref) => fetch(ref);
}
