import 'package:app_hardener/data/remote/pull_request_file_dto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses required fields', () {
    final dto = PullRequestFileDto.fromJson({
      'filename': 'lib/main.dart',
      'status': 'modified',
      'changes': 3,
      'patch': '@@ -1 +1 @@\n+ok',
    });

    expect(dto.filename, 'lib/main.dart');
    expect(dto.status, 'modified');
    expect(dto.changes, 3);
    expect(dto.patch, '@@ -1 +1 @@\n+ok');
  });

  test('patch missing or null becomes null', () {
    expect(
      PullRequestFileDto.fromJson({
        'filename': 'image.png',
        'status': 'modified',
        'changes': 1,
      }).patch,
      isNull,
    );
    expect(
      PullRequestFileDto.fromJson({
        'filename': 'image.png',
        'status': 'modified',
        'changes': 1,
        'patch': null,
      }).patch,
      isNull,
    );
  });

  test('invalid filename throws a format exception', () {
    expect(
      () => PullRequestFileDto.fromJson({'filename': 42, 'status': 'modified'}),
      throwsFormatException,
    );
  });

  test('empty filename throws a format exception', () {
    expect(
      () => PullRequestFileDto.fromJson({
        'filename': '   ',
        'status': 'modified',
      }),
      throwsFormatException,
    );
  });

  test('unexpected optional field types are handled defensively', () {
    final dto = PullRequestFileDto.fromJson({
      'filename': 'lib/main.dart',
      'status': <String, Object>{'unexpected': true},
      'changes': <String, Object>{'unexpected': true},
      'patch': 42,
    });

    expect(dto.status, '');
    expect(dto.changes, 0);
    expect(dto.patch, isNull);
  });
}
