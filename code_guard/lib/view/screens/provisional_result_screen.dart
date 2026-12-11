import 'package:material_ui/material_ui.dart';

import '../../domain/model/analysis_input.dart';

/// Placeholder until the result screen from issue #7 exists: it only shows
/// what the input screen handed over.
class ProvisionalResultScreen extends StatelessWidget {
  const ProvisionalResultScreen({super.key, required this.input});

  final AnalysisInput input;

  static String describe(AnalysisInput input) => switch (input) {
    PullRequestInput(:final ref, :final lines) =>
      'PR $ref, ${_plural(lines.length, 'linha adicionada', 'linhas adicionadas')}',
    SnippetInput(:final lines) =>
      'Trecho "${lines.isEmpty ? '' : lines.first.file}", '
          '${_plural(lines.length, 'linha', 'linhas')}',
    FilesInput(:final lines) =>
      '${_plural(lines.map((line) => line.file).toSet().length, 'arquivo', 'arquivos')}, '
          '${_plural(lines.length, 'linha', 'linhas')}',
  };

  static String _plural(int count, String one, String many) =>
      '$count ${count == 1 ? one : many}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Análise')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recebido:', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(describe(input), style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            Text(
              'Tela provisória: o resultado da análise chega com a issue #7.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
