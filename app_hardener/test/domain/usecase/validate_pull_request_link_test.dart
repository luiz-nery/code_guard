import 'package:app_hardener/domain/model/analysis_failure.dart';
import 'package:app_hardener/domain/model/pull_request_ref.dart';
import 'package:app_hardener/domain/model/result.dart';
import 'package:app_hardener/domain/usecase/validate_pull_request_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const validate = ValidatePullRequestLink();
  const flutterPr = PullRequestRef(
    owner: 'flutter',
    repo: 'flutter',
    number: 123,
  );

  void expectValid(String input, PullRequestRef expected) {
    final result = validate(input);
    expect(result, isA<Success<PullRequestRef>>(), reason: input);
    expect((result as Success<PullRequestRef>).value, expected);
  }

  void expectInvalid(String input) {
    final result = validate(input);
    expect(result, isA<Failure<PullRequestRef>>(), reason: input);
    expect((result as Failure<PullRequestRef>).failure, isA<InvalidLink>());
  }

  group('examples from issue #5', () {
    test('accepts a full https link', () {
      expectValid('https://github.com/flutter/flutter/pull/123', flutterPr);
    });

    test('accepts a link without scheme and with /files', () {
      expectValid('github.com/flutter/flutter/pull/123/files', flutterPr);
    });

    test('accepts a link with a fragment', () {
      expectValid(
        'https://github.com/flutter/flutter/pull/123#discussion_r1',
        flutterPr,
      );
    });

    test('rejects an issue link', () {
      expectInvalid('https://github.com/flutter/flutter/issues/123');
    });

    test('rejects a link without number', () {
      expectInvalid('https://github.com/flutter/flutter/pull/');
    });

    test('rejects a look-alike host', () {
      expectInvalid('https://github.com.evil.com/a/b/pull/1');
    });

    test('rejects another host', () {
      expectInvalid('https://gitlab.com/a/b/-/merge_requests/1');
    });

    test('rejects a negative number', () {
      expectInvalid('https://github.com/a/b/pull/-1');
    });
  });

  group('other accepted forms', () {
    test('www, trailing slash, query and suffixes', () {
      for (final input in [
        'https://www.github.com/flutter/flutter/pull/123',
        'www.github.com/flutter/flutter/pull/123',
        'https://github.com/flutter/flutter/pull/123/',
        'https://github.com/flutter/flutter/pull/123?w=1',
        'https://github.com/flutter/flutter/pull/123/commits',
        'https://github.com/flutter/flutter/pull/123/commits/abc123',
        '  https://GitHub.com/flutter/flutter/pull/123  ',
      ]) {
        expectValid(input, flutterPr);
      }
    });

    test('names with dot, dash and underscore', () {
      expectValid(
        'https://github.com/my-org_1/repo.name/pull/7',
        const PullRequestRef(owner: 'my-org_1', repo: 'repo.name', number: 7),
      );
    });
  });

  group('other rejected forms', () {
    test('rejects these inputs', () {
      for (final input in [
        '',
        '   ',
        'http://github.com/a/b/pull/1',
        'ftp://github.com/a/b/pull/1',
        'https://evil.com/github.com/a/b/pull/1',
        'https://user@github.com/a/b/pull/1',
        'https://github.com:8443/a/b/pull/1',
        'https://github.com/a/b/pull/0',
        'https://github.com/a/b/pull/1.5',
        'https://github.com/a/b/pull/abc',
        'https://github.com/a/b/pull/99999999999',
        'https://github.com/a/b/pulls/1',
        'https://github.com/a/b/pull/1/settings',
        'https://github.com/a/pull/1',
        'https://github.com/a%20b/c/pull/1',
        'https://github.com/a b/c/pull/1',
        'javascript:alert(1)',
      ]) {
        expectInvalid(input);
      }
    });
  });
}
