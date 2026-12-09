import 'package:app_hardener/domain/model/analysis_failure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('analysis failure hierarchy contains the required failure types', () {
    const failures = <AnalysisFailure>[
      InvalidLink(),
      PullRequestNotFound(),
      RateLimited(),
      NoConnection(),
      LimitExceeded(),
      UnexpectedFailure(),
    ];

    expect(failures, hasLength(6));
  });
}
