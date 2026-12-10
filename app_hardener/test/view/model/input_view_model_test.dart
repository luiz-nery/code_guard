import 'dart:async';

import 'package:app_hardener/domain/model/analysis_input.dart';
import 'package:app_hardener/domain/model/input_limits.dart';
import 'package:app_hardener/domain/model/line.dart';
import 'package:app_hardener/domain/model/pull_request_ref.dart';
import 'package:app_hardener/domain/model/pull_request_result.dart';
import 'package:app_hardener/domain/model/result.dart';
import 'package:app_hardener/domain/model/analysis_failure.dart';
import 'package:app_hardener/domain/model/uploaded_file.dart';
import 'package:app_hardener/domain/usecase/pick_uploaded_files.dart';
import 'package:app_hardener/view/model/input_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_uploaded_file_repository.dart';
import '../../fakes/fake_pull_request_repository.dart';

void main() {
  late FakeUploadedFileRepository repository;
  late FakePullRequestRepository pullRepository;
  late InputViewModel viewModel;

  setUp(() {
    repository = FakeUploadedFileRepository();
    pullRepository = FakePullRequestRepository();
    viewModel = InputViewModel(
      pickUploadedFiles: PickUploadedFiles(repository),
      pullRequestRepository: pullRepository,
    );
  });

  group('link', () {
    test('empty field: no error and cannot analyze', () {
      expect(viewModel.showLinkError, isFalse);
      expect(viewModel.canAnalyze, isFalse);
      expect(viewModel.buildInput(), isNull);
    });

    test('invalid link: shows error and cannot analyze', () {
      viewModel.updateLink('https://github.com/a/b/issues/1');

      expect(viewModel.showLinkError, isTrue);
      expect(viewModel.canAnalyze, isFalse);
    });

    test('valid link: fetches the PR and builds PullRequestInput', () async {
      pullRepository.result = const Success(
        PullRequestResult(
          lines: <Line>[
            Line(file: 'lib/main.dart', number: 7, text: '+secret'),
          ],
          unanalyzedFiles: <UnanalyzedFile>[
            UnanalyzedFile(
              filename: 'pubspec.lock',
              reason: 'Lockfile não é analisado.',
            ),
          ],
        ),
      );
      viewModel.updateLink('github.com/flutter/flutter/pull/123');

      final input = await viewModel.analyze();
      expect(input, isA<PullRequestInput>());
      final pullInput = input as PullRequestInput;
      expect(
        pullRepository.requestedRef,
        const PullRequestRef(owner: 'flutter', repo: 'flutter', number: 123),
      );
      expect(pullInput.ref, pullRepository.requestedRef);
      expect(pullInput.lines.single.text, '+secret');
      expect(pullInput.unanalyzedFiles.single.filename, 'pubspec.lock');
    });

    test('failure is propagated and analysis does not complete', () async {
      pullRepository.result = const Failure(PullRequestNotFound());
      viewModel.updateLink('github.com/flutter/flutter/pull/123');

      expect(await viewModel.analyze(), isNull);
      expect(viewModel.pullRequestFailure, isA<PullRequestNotFound>());
    });

    test('analysis remains pending until the repository responds', () async {
      pullRepository.pending = Completer<Result<PullRequestResult>>();
      viewModel.updateLink('github.com/flutter/flutter/pull/123');

      final future = viewModel.analyze();
      expect(viewModel.isAnalyzing, isTrue);

      pullRepository.pending!.complete(
        const Success(
          PullRequestResult(
            lines: <Line>[Line(file: 'a.dart', number: 1, text: 'x')],
            unanalyzedFiles: [],
          ),
        ),
      );
      expect(await future, isA<PullRequestInput>());
      expect(viewModel.isAnalyzing, isFalse);
    });
  });

  group('snippet', () {
    setUp(() => viewModel.selectMode(InputMode.snippet));

    test('blank snippet cannot be analyzed', () {
      viewModel.updateSnippet('  \n ');
      expect(viewModel.canAnalyze, isFalse);
    });

    test('lines numbered from 1 under the default name', () {
      viewModel.updateSnippet('a\nb');

      final lines = (viewModel.buildInput() as SnippetInput).lines;
      expect(lines.map((line) => line.number), [1, 2]);
      expect(lines.map((line) => line.file).toSet(), {'trecho'});
    });

    test('uses the file name the user typed', () {
      viewModel.updateSnippetFileName(' config.js ');
      viewModel.updateSnippet('x');

      expect(
        (viewModel.buildInput() as SnippetInput).lines.single.file,
        'config.js',
      );
    });

    test('over 200 KB: warns and cannot analyze', () {
      viewModel.updateSnippet('a' * (InputLimits.maxSnippetBytes + 1));

      expect(viewModel.snippetTooLarge, isTrue);
      expect(viewModel.canAnalyze, isFalse);
    });
  });

  group('files', () {
    setUp(() => viewModel.selectMode(InputMode.files));

    test('two files: lines identified by each file name', () async {
      repository.next = [textFile('a.dart', 'x\ny'), textFile('b.dart', 'z')];
      await viewModel.pickFiles();

      final lines = (viewModel.buildInput() as FilesInput).lines;
      expect(lines.map((line) => '${line.file}:${line.number}'), [
        'a.dart:1',
        'a.dart:2',
        'b.dart:1',
      ]);
    });

    test(
      'a rejected file stays listed and the others are still analyzed',
      () async {
        repository.next = [textFile('a.dart', 'x'), binaryFile('logo.png')];
        await viewModel.pickFiles();

        expect(viewModel.files, hasLength(2));
        expect(viewModel.acceptedFileCount, 1);
        expect(viewModel.canAnalyze, isTrue);
        expect(
          (viewModel.buildInput() as FilesInput).lines.single.file,
          'a.dart',
        );
      },
    );

    test('only rejected files cannot be analyzed', () async {
      repository.next = [binaryFile('logo.png')];
      await viewModel.pickFiles();

      expect(viewModel.canAnalyze, isFalse);
    });

    test('picking again appends, and remove takes one out', () async {
      repository.next = [textFile('a.dart', 'x')];
      await viewModel.pickFiles();
      repository.next = [textFile('b.dart', 'y')];
      await viewModel.pickFiles();

      viewModel.removeFileAt(0);

      expect(viewModel.files.map((file) => file.name), ['b.dart']);
    });

    test('picking the same file again does not duplicate it', () async {
      repository.next = [textFile('a.dart', 'x')];
      await viewModel.pickFiles();
      repository.next = [textFile('a.dart', 'x'), textFile('b.dart', 'y')];
      await viewModel.pickFiles();

      expect(viewModel.files.map((file) => file.name), ['a.dart', 'b.dart']);
    });

    test('more than 20 files: warns and cannot analyze', () async {
      repository.next = [
        for (var i = 0; i <= InputLimits.maxFiles; i++)
          textFile('f$i.dart', 'x'),
      ];
      await viewModel.pickFiles();

      expect(viewModel.tooManyFiles, isTrue);
      expect(viewModel.canAnalyze, isFalse);

      viewModel.removeFileAt(0);
      expect(viewModel.canAnalyze, isTrue);
    });

    test('more than 1 MB in total: warns and cannot analyze', () async {
      const half = InputLimits.maxTotalFileBytes ~/ 2;
      repository.next = [
        textFile('a.txt', 'x', size: half),
        textFile('b.txt', 'y', size: half + 1),
      ];
      await viewModel.pickFiles();

      expect(viewModel.filesTooLarge, isTrue);
      expect(viewModel.canAnalyze, isFalse);
    });

    test('picker error is reported and keeps previous files', () async {
      repository.next = [textFile('a.dart', 'x')];
      await viewModel.pickFiles();
      repository.error = StateError('boom');
      await viewModel.pickFiles();

      expect(viewModel.pickFailed, isTrue);
      expect(viewModel.isPicking, isFalse);
      expect(viewModel.files, hasLength(1));
    });

    test('dialog returning after dispose does not throw', () async {
      repository.pending = Completer<List<UploadedFile>>();
      final picking = viewModel.pickFiles();

      viewModel.dispose();
      repository.pending!.complete([textFile('a.dart', 'x')]);

      await expectLater(picking, completes);
    });
  });
}
