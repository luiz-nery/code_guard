import 'package:app_hardener/di/dependencies.dart';
import 'package:app_hardener/domain/usecase/pick_uploaded_files.dart';
import 'package:app_hardener/domain/model/pull_request_result.dart';
import 'package:app_hardener/domain/model/result.dart';
import 'package:app_hardener/domain/model/line.dart';
import 'package:app_hardener/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../fakes/fake_uploaded_file_repository.dart';
import '../../fakes/fake_pull_request_repository.dart';

void main() {
  late FakeUploadedFileRepository repository;
  late FakePullRequestRepository pullRequestRepository;

  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(1280, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    repository = FakeUploadedFileRepository();
    pullRequestRepository = FakePullRequestRepository(
      result: const Success(
        PullRequestResult(
          lines: <Line>[Line(file: 'lib/main.dart', number: 1, text: 'ok')],
          unanalyzedFiles: [],
        ),
      ),
    );
    await tester.pumpWidget(
      CodeGuardApp(
        dependencies: Dependencies(
          pickUploadedFiles: PickUploadedFiles(repository),
          pullRequestRepository: pullRequestRepository,
        ),
      ),
    );
  }

  FilledButton analyzeButton(WidgetTester tester) => tester
      .widget<FilledButton>(find.widgetWithText(FilledButton, 'Analisar'));

  testWidgets('shows the app name and starts with Analisar disabled', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('CodeGuard'), findsOneWidget);
    expect(find.text('Link do PR'), findsOneWidget);
    expect(find.text('Colar código'), findsOneWidget);
    expect(find.text('Enviar arquivos'), findsOneWidget);
    expect(analyzeButton(tester).onPressed, isNull);
  });

  testWidgets('invalid link shows the error below the field', (tester) async {
    await pumpApp(tester);

    await tester.enterText(
      find.byKey(const Key('link-field')),
      'https://gitlab.com/a/b',
    );
    await tester.pump();

    expect(find.textContaining('Link inválido'), findsOneWidget);
    expect(analyzeButton(tester).onPressed, isNull);
  });

  testWidgets('valid link goes to the analysis with owner, repo and number', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.enterText(
      find.byKey(const Key('link-field')),
      'https://github.com/flutter/flutter/pull/123',
    );
    await tester.pump();
    expect(find.textContaining('Link inválido'), findsNothing);

    await tester.tap(find.text('Analisar'));
    await tester.pumpAndSettle();

    expect(find.text('PR flutter/flutter#123'), findsNWidgets(2));
    expect(find.text('1 arquivo(s) analisado(s)'), findsOneWidget);
    expect(find.text('0 arquivo(s) não analisado(s)'), findsOneWidget);
  });

  testWidgets('pasted snippet goes to the analysis with its lines', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Colar código'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('snippet-field')), 'a\nb\nc');
    await tester.pump();
    await tester.tap(find.text('Analisar'));
    await tester.pumpAndSettle();

    expect(find.text('Trecho "trecho", 3 linhas'), findsOneWidget);
  });

  testWidgets('text survives switching modes', (tester) async {
    await pumpApp(tester);

    await tester.enterText(
      find.byKey(const Key('link-field')),
      'github.com/a/b/pull/1',
    );
    await tester.tap(find.text('Colar código'));
    await tester.pump();
    await tester.tap(find.text('Link do PR'));
    await tester.pump();

    expect(find.text('github.com/a/b/pull/1'), findsOneWidget);
    expect(analyzeButton(tester).onPressed, isNotNull);
  });

  testWidgets('files: lists them, flags the binary one and allows removing', (
    tester,
  ) async {
    await pumpApp(tester);
    repository.next = [textFile('a.dart', 'x\ny'), binaryFile('logo.png')];

    await tester.tap(find.text('Enviar arquivos'));
    await tester.pump();
    await tester.tap(find.text('Selecionar arquivos'));
    await tester.pump();

    expect(find.text('a.dart'), findsOneWidget);
    expect(find.text('Recusado: arquivo binário'), findsOneWidget);
    expect(analyzeButton(tester).onPressed, isNotNull);

    await tester.tap(find.byTooltip('Remover a.dart'));
    await tester.pump();

    expect(find.text('a.dart'), findsNothing);
    expect(analyzeButton(tester).onPressed, isNull);
  });

  testWidgets('fits a 360 px wide phone screen', (tester) async {
    await pumpApp(tester, size: const Size(360, 740));

    for (final mode in ['Colar código', 'Enviar arquivos', 'Link do PR']) {
      await tester.tap(find.text(mode));
      await tester.pump();
    }

    expect(tester.takeException(), isNull);
  });
}
