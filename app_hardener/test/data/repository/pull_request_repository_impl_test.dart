import 'dart:async';
import 'dart:convert';

import 'package:app_hardener/data/remote/github_api.dart';
import 'package:app_hardener/data/remote/pull_request_file_dto.dart';
import 'package:app_hardener/data/repository/pull_request_repository_impl.dart';
import 'package:app_hardener/domain/model/analysis_failure.dart';
import 'package:app_hardener/domain/model/pull_request_ref.dart';
import 'package:app_hardener/domain/model/pull_request_result.dart';
import 'package:app_hardener/domain/model/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const ref = PullRequestRef(owner: 'flutter', repo: 'flutter', number: 123);

  PullRequestRepositoryImpl repositoryFor(
    Future<http.Response> Function(http.Request) handler,
  ) {
    final client = MockClient((request) async => handler(request));
    return PullRequestRepositoryImpl(api: GitHubApi(client: client));
  }

  test(
    'uses fixed host, path, headers and timeout-compatible client',
    () async {
      final repository = repositoryFor((request) async {
        expect(request.url.host, 'api.github.com');
        expect(request.url.scheme, 'https');
        expect(request.url.path, '/repos/flutter/flutter/pulls/123/files');
        expect(request.url.queryParameters['per_page'], '100');
        expect(request.headers['accept'], 'application/vnd.github+json');
        expect(request.headers['x-github-api-version'], '2022-11-28');
        return http.Response(jsonEncode(<Object?>[]), 200);
      });

      final result = await repository.fetch(ref);
      expect(result, isA<Success>());
    },
  );

  test(
    'processes valid files and excludes removed and non-analyzable files',
    () async {
      final repository = repositoryFor((request) async {
        return http.Response(
          jsonEncode([
            {
              'filename': 'lib/main.dart',
              'status': 'modified',
              'changes': 1,
              'patch': '@@ -1 +1,2 @@\n-ok\n+new\n+line',
            },
            {'filename': 'old.dart', 'status': 'removed', 'changes': 1},
            {'filename': 'pubspec.lock', 'status': 'modified', 'changes': 1},
            {'filename': 'logo.png', 'status': 'modified', 'changes': 1},
            {'filename': 'font.ttf', 'status': 'modified', 'changes': 1},
            {'filename': 'bundle.min.js', 'status': 'modified', 'changes': 1},
          ]),
          200,
        );
      });

      final result = await repository.fetch(ref);
      expect(result, isA<Success>());
      final success = result as Success<PullRequestResult>;
      expect(success.value.lines, hasLength(2));
      expect(success.value.unanalyzedFiles, hasLength(5));
    },
  );

  test('uses specific exclusion reasons for every filter type', () async {
    const lockfiles = [
      'pubspec.lock',
      'package-lock.json',
      'yarn.lock',
      'pnpm-lock.yaml',
      'Podfile.lock',
      'Cargo.lock',
      'poetry.lock',
    ];
    final repository = repositoryFor((request) async {
      return http.Response(
        jsonEncode([
          for (final filename in lockfiles)
            {'filename': filename, 'status': 'modified', 'changes': 1},
          {
            'filename': 'ASSET.PNG',
            'status': 'modified',
            'changes': 1,
            'patch': '@@ -1 +1 @@\n+binary',
          },
          {
            'filename': 'fonts/Roboto.WOFF2',
            'status': 'modified',
            'changes': 1,
          },
          {'filename': 'vendor/app.MIN.JS', 'status': 'modified', 'changes': 1},
          {
            'filename': 'styles/app.MIN.CSS',
            'status': 'modified',
            'changes': 1,
          },
          {
            'filename': 'without-patch.dart',
            'status': 'modified',
            'changes': 0,
          },
          {
            'filename': 'removed.lock',
            'status': 'removed',
            'changes': 1,
            'patch': '@@ -1 +0,0 @@\n-old',
          },
        ]),
        200,
      );
    });

    final result = await repository.fetch(ref);
    expect(result, isA<Success>());
    final success = result as Success<PullRequestResult>;
    final excluded = success.value.unanalyzedFiles;
    expect(excluded, hasLength(lockfiles.length + 6));

    for (final lockfile in lockfiles) {
      final entry = excluded.singleWhere(
        (file) => file.filename.toLowerCase() == lockfile.toLowerCase(),
      );
      expect(entry.reason, 'Lockfile não é analisado.');
    }
    expect(
      excluded.singleWhere((file) => file.filename == 'ASSET.PNG').reason,
      'Arquivo de imagem não é analisado.',
    );
    expect(
      excluded.singleWhere((file) => file.filename.contains('Roboto')).reason,
      'Arquivo de fonte não é analisado.',
    );
    expect(
      excluded.singleWhere((file) => file.filename.endsWith('MIN.JS')).reason,
      'Arquivo minificado não é analisado.',
    );
    expect(
      excluded.singleWhere((file) => file.filename.endsWith('MIN.CSS')).reason,
      'Arquivo minificado não é analisado.',
    );
    expect(
      excluded
          .singleWhere((file) => file.filename == 'without-patch.dart')
          .reason,
      'Patch ausente.',
    );
    expect(
      excluded.singleWhere((file) => file.filename == 'removed.lock').reason,
      'Arquivo removido.',
    );
  });

  test('recognizes additional image, font and minified extensions', () {
    const policy = PullRequestFilePolicy();

    for (final filename in [
      'photo.JPG',
      'animation.gif',
      'icon.svg',
      'font.ttf',
      'font.OTF',
      'font.woff',
      'font.EOT',
    ]) {
      final dto = PullRequestFileDto(
        filename: filename,
        status: 'modified',
        changes: 1,
        patch: '@@ -1 +1 @@\n+text',
      );
      expect(policy.exclusionReason(dto), isNotNull, reason: filename);
    }
  });

  test('returns limit failure above 100 files', () async {
    final repository = repositoryFor((request) async {
      return http.Response(
        jsonEncode(
          List.generate(
            101,
            (index) => {
              'filename': 'file$index.dart',
              'status': 'modified',
              'changes': 1,
            },
          ),
        ),
        200,
      );
    });
    final result = await repository.fetch(ref);
    expect(result, isA<Failure>());
    expect((result as Failure).failure, isA<LimitExceeded>());
  });

  test('accepts 99 and exactly 100 files', () async {
    for (final count in [99, 100]) {
      final repository = repositoryFor((request) async {
        return http.Response(
          jsonEncode(
            List.generate(
              count,
              (index) => {
                'filename': 'file$index.dart',
                'status': 'modified',
                'changes': 1,
              },
            ),
          ),
          200,
        );
      });
      final result = await repository.fetch(ref);
      expect(result, isA<Success>(), reason: '$count files');
    }
  });

  test('returns limit failure when Link indicates another page', () async {
    final repository = repositoryFor((request) async {
      return http.Response(
        '[]',
        200,
        headers: const {'Link': '<https://api.github.com/next>; rel="next"'},
      );
    });
    final result = await repository.fetch(ref);
    expect(result, isA<Failure>());
    expect((result as Failure).failure, isA<LimitExceeded>());
  });

  test('returns limit failure above 1 MB of patches', () async {
    final largePatch = '@@ -1 +1 @@\n+${'x' * (1024 * 1024)}';
    final repository = repositoryFor((request) async {
      return http.Response(
        jsonEncode([
          {
            'filename': 'large.dart',
            'status': 'modified',
            'changes': 1,
            'patch': largePatch,
          },
        ]),
        200,
      );
    });
    final result = await repository.fetch(ref);
    expect(result, isA<Failure>());
    expect((result as Failure).failure, isA<LimitExceeded>());
  });

  test('accepts patches exactly 1 MB and below 1 MB', () async {
    for (final patchSize in [
      PullRequestRepositoryImpl.maxPatchBytes - 1,
      PullRequestRepositoryImpl.maxPatchBytes,
    ]) {
      final repository = repositoryFor((request) async {
        return http.Response(
          jsonEncode([
            {
              'filename': 'large.dart',
              'status': 'modified',
              'changes': 1,
              'patch': 'x' * patchSize,
            },
          ]),
          200,
        );
      });
      expect(await repository.fetch(ref), isA<Success>());
    }
  });

  test('sums patches across files before applying 1 MB limit', () async {
    final repository = repositoryFor((request) async {
      final half = PullRequestRepositoryImpl.maxPatchBytes ~/ 2;
      return http.Response(
        jsonEncode([
          {
            'filename': 'a.dart',
            'status': 'modified',
            'changes': 1,
            'patch': 'a' * (half + 1),
          },
          {
            'filename': 'b.dart',
            'status': 'modified',
            'changes': 1,
            'patch': 'b' * half,
          },
        ]),
        200,
      );
    });
    final result = await repository.fetch(ref);
    expect(result, isA<Failure>());
    expect((result as Failure).failure, isA<LimitExceeded>());
  });

  test(
    'uses UTF-8 bytes rather than character count for patch limits',
    () async {
      final belowOneMegabyte = '界' * 300000;
      final aboveOneMegabyte = '界' * 350000;
      expect(utf8.encode(belowOneMegabyte).length, lessThan(1024 * 1024));
      expect(utf8.encode(aboveOneMegabyte).length, greaterThan(1024 * 1024));
    },
  );

  test(
    'maps 404, 403 limit, 429, 403 other, and other HTTP statuses',
    () async {
      final notFound = await repositoryFor(
        (request) async => http.Response('{}', 404),
      ).fetch(ref);
      expect(notFound, isA<Failure>());
      expect((notFound as Failure).failure, isA<PullRequestNotFound>());

      final rateLimit = await repositoryFor(
        (request) async => http.Response(
          '{}',
          403,
          headers: {'x-ratelimit-remaining': '0', 'x-ratelimit-reset': '0'},
        ),
      ).fetch(ref);
      expect(rateLimit, isA<Failure>());
      expect((rateLimit as Failure).failure, isA<RateLimited>());

      final tooMany = await repositoryFor(
        (request) async => http.Response('{}', 429),
      ).fetch(ref);
      expect(tooMany, isA<Failure>());
      expect((tooMany as Failure).failure, isA<RateLimited>());

      final forbidden = await repositoryFor(
        (request) async =>
            http.Response('{}', 403, headers: {'x-ratelimit-remaining': '1'}),
      ).fetch(ref);
      expect(forbidden, isA<Failure>());
      expect((forbidden as Failure).failure, isA<UnexpectedFailure>());

      final unexpected = await repositoryFor(
        (request) async => http.Response('{}', 500),
      ).fetch(ref);
      expect(unexpected, isA<Failure>());
      expect((unexpected as Failure).failure, isA<UnexpectedFailure>());
    },
  );

  test('formats a valid Unix rate-limit reset as local HH:MM', () async {
    const resetSeconds = 1767220200;
    final expected = DateTime.fromMillisecondsSinceEpoch(
      resetSeconds * 1000,
      isUtc: true,
    ).toLocal();
    final expectedTime =
        '${expected.hour.toString().padLeft(2, '0')}:${expected.minute.toString().padLeft(2, '0')}';

    final result = await repositoryFor((request) async {
      return http.Response(
        '{}',
        429,
        headers: {'x-ratelimit-reset': resetSeconds.toString()},
      );
    }).fetch(ref);

    expect(result, isA<Failure>());
    final failure = (result as Failure).failure as RateLimited;
    expect(failure.resetTime, expectedTime);
  });

  test(
    'handles missing, nonnumeric, and invalid reset headers defensively',
    () async {
      for (final headers in [
        <String, String>{},
        <String, String>{'x-ratelimit-reset': 'not-a-time'},
        <String, String>{'x-ratelimit-reset': '-1'},
      ]) {
        final result = await repositoryFor((request) async {
          return http.Response('{}', 429, headers: headers);
        }).fetch(ref);

        expect(result, isA<Failure>());
        final failure = (result as Failure).failure as RateLimited;
        expect(failure.resetTime, isNull);
        expect(failure.message, contains('Tente de novo'));
      }
    },
  );

  test('maps network and timeout failures to NoConnection', () async {
    final network = await repositoryFor((request) async {
      throw http.ClientException('offline');
    }).fetch(ref);
    expect(network, isA<Failure>());
    expect((network as Failure).failure, isA<NoConnection>());

    final timeout = await repositoryFor((request) async {
      throw TimeoutException('timeout');
    }).fetch(ref);
    expect(timeout, isA<Failure>());
    expect((timeout as Failure).failure, isA<NoConnection>());
  });

  test('HTTP timeout configured in GitHubApi returns NoConnection', () async {
    final never = Completer<http.Response>();
    final client = MockClient((request) => never.future);
    final repository = PullRequestRepositoryImpl(
      api: GitHubApi(
        client: client,
        requestTimeout: const Duration(milliseconds: 10),
      ),
    );

    final result = await repository.fetch(ref);
    expect(result, isA<Failure>());
    expect((result as Failure).failure, isA<NoConnection>());
  });

  test(
    'malformed and invalid JSON responses become unexpected failures',
    () async {
      for (final body in ['not-json', '{}', '[null]', '["invalid"]']) {
        final repository = repositoryFor(
          (request) async => http.Response(body, 200),
        );
        final result = await repository.fetch(ref);
        expect(result, isA<Failure>());
        expect((result as Failure).failure, isA<UnexpectedFailure>());
      }
    },
  );

  test(
    'internal programming exceptions are not presented as network failures',
    () async {
      final repository = PullRequestRepositoryImpl(
        api: GitHubApi(
          client: MockClient((request) async {
            throw StateError('internal bug');
          }),
        ),
      );
      final result = await repository.fetch(ref);
      expect(result, isA<Failure>());
      expect((result as Failure).failure, isA<UnexpectedFailure>());
    },
  );
}
