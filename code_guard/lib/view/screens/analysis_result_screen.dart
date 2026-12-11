import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../di/dependencies.dart';
import '../../domain/model/analysis_failure.dart';
import '../../domain/model/analysis_input.dart';
import '../../domain/model/analysis_result.dart';
import '../../domain/model/finding.dart';
import '../../domain/model/severity.dart';
import '../../domain/usecase/analyze_files.dart';
import '../../domain/usecase/analyze_snippet.dart';
import '../model/analysis_state.dart';
import '../model/analysis_view_model.dart';
import '../widgets/finding_list_item.dart';
import 'finding_detail_screen.dart';

class AnalysisResultScreen extends StatefulWidget {
  const AnalysisResultScreen({
    super.key,
    required this.input,
    required this.dependencies,
  });

  final AnalysisInput input;
  final Dependencies dependencies;

  @override
  State<AnalysisResultScreen> createState() => _AnalysisResultScreenState();
}

class _AnalysisResultScreenState extends State<AnalysisResultScreen> {
  late final AnalysisViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = AnalysisViewModel(
      analyzePullRequest: widget.dependencies.pullRequestAnalyzer,
      analyzeSnippet: widget.dependencies.analyzeSnippet ?? AnalyzeSnippet(),
      analyzeFiles: widget.dependencies.analyzeFiles ?? AnalyzeFiles(),
    );
    Future<void>.microtask(() => _viewModel.analyze(widget.input));
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.input is PullRequestInput
              ? 'PR ${(widget.input as PullRequestInput).ref}'
              : 'Resultado da análise',
        ),
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => _buildState(context, _viewModel.state),
      ),
    );
  }

  Widget _buildState(BuildContext context, AnalysisState state) {
    if (state is AnalysisLoading) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              if (widget.input is PullRequestInput)
                Text(
                  'PR ${(widget.input as PullRequestInput).ref}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              const SizedBox(height: 8),
              Text(state.stage, textAlign: TextAlign.center),
              if (state.total > 0) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(value: state.processed / state.total),
              ],
            ],
          ),
        ),
      );
    }

    if (state is AnalysisError) {
      return _ErrorState(
        failure: state.failure,
        onRetry: _viewModel.retry,
        onBack: () => Navigator.of(context).pop(),
      );
    }

    final result = state is AnalysisSuccess
        ? state.result
        : (state as AnalysisEmpty).result;
    return _ResultBody(
      result: result,
      isEmpty: state is AnalysisEmpty,
      onFindingTap: (finding) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => FindingDetailScreen(finding: finding),
        ),
      ),
    );
  }
}

class _ResultBody extends StatelessWidget {
  const _ResultBody({
    required this.result,
    required this.isEmpty,
    required this.onFindingTap,
  });

  final AnalysisResult result;
  final bool isEmpty;
  final void Function(Finding finding) onFindingTap;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final counts = <Severity, int>{
      for (final severity in Severity.values)
        severity: result.findings
            .where((finding) => finding.rule.severity == severity)
            .length,
    };

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: EdgeInsets.all(width < 600 ? 12 : 20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (result.sourceUrl == null) ...[
                        if (result.sourceTitle.startsWith('Trecho '))
                          Text(
                            'Trecho colado',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        Text(
                          result.sourceTitle,
                          style: result.sourceTitle.startsWith('Trecho ')
                              ? Theme.of(context).textTheme.bodyMedium
                              : Theme.of(context).textTheme.titleLarge,
                        ),
                      ] else
                        TextButton(
                          onPressed: () => launchUrl(
                            Uri.parse(result.sourceUrl!),
                            mode: LaunchMode.externalApplication,
                          ),
                          child: Text('PR ${result.sourceTitle}'),
                        ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(label: Text('Alta: ${counts[Severity.high]}')),
                          Chip(
                            label: Text('Média: ${counts[Severity.medium]}'),
                          ),
                          Chip(label: Text('Baixa: ${counts[Severity.low]}')),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('${result.analyzedFiles} arquivo(s) analisado(s)'),
                      Text(
                        '${result.unanalyzedFiles.length} arquivo(s) não analisado(s)',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (result.allFilesUnanalyzed)
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Nenhum arquivo pôde ser analisado. Veja os motivos abaixo antes de considerar o resultado.',
                    ),
                  ),
                )
              else if (isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nenhum problema encontrado pelas regras atuais.',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 12),
                        const Text('Regras aplicadas:'),
                        for (final rule in result.appliedRules)
                          Text('• ${rule.id}: ${rule.title}'),
                        const SizedBox(height: 8),
                        const Text(
                          'Isso não é garantia de que o código esteja seguro.',
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final finding in result.findings)
                  FindingListItem(
                    finding: finding,
                    onTap: () => onFindingTap(finding),
                  ),
              if (result.unanalyzedFiles.isNotEmpty) ...[
                const SizedBox(height: 12),
                ExpansionTile(
                  title: const Text('Arquivos não analisados'),
                  children: [
                    for (final file in result.unanalyzedFiles)
                      ListTile(
                        title: Text(file.name),
                        subtitle: Text(file.reason),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.failure,
    required this.onRetry,
    required this.onBack,
  });

  final AnalysisFailure failure;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final message = switch (failure) {
      InvalidLink() => 'O link do pull request é inválido.',
      PullRequestNotFound() => 'O pull request não foi encontrado.',
      RateLimited() =>
        'O limite do GitHub foi atingido. Tente novamente mais tarde.',
      NoConnection() => 'Não foi possível conectar ao GitHub.',
      LimitExceeded() => 'O limite de entrada foi excedido.',
      UnexpectedFailure() => 'Ocorreu um erro inesperado durante a análise.',
    };

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Tentar de novo'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: onBack, child: const Text('Voltar')),
            ],
          ),
        ),
      ),
    );
  }
}
