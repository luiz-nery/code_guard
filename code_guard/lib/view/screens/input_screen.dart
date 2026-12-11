import 'package:material_ui/material_ui.dart';

import '../../di/dependencies.dart';
import '../../domain/model/analysis_input.dart';
import '../../domain/model/input_limits.dart';
import '../../domain/model/uploaded_file.dart';
import '../model/input_view_model.dart';
import '../widgets/format_bytes.dart';

class InputScreen extends StatefulWidget {
  const InputScreen({
    super.key,
    required this.dependencies,
    required this.onAnalyze,
  });

  final Dependencies dependencies;
  final ValueChanged<AnalysisInput> onAnalyze;

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  // Owned by the State, not by build(): they must survive rebuilds and mode
  // switches, and be disposed exactly once.
  late final InputViewModel _viewModel;
  final _linkController = TextEditingController();
  final _snippetController = TextEditingController();
  final _fileNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel = InputViewModel(
      pickUploadedFiles: widget.dependencies.pickUploadedFiles,
      validatePullRequestLink: widget.dependencies.validatePullRequestLink,
      splitIntoLines: widget.dependencies.splitIntoLines,
      pullRequestRepository: widget.dependencies.pullRequestRepository,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _linkController.dispose();
    _snippetController.dispose();
    _fileNameController.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final input = await _viewModel.analyze();
    if (input != null) widget.onAnalyze(input);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('CodeGuard', style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Encontre segredos expostos, SQL injection e URLs sem TLS '
                    'no seu código antes do merge.',
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  _ModeSelector(
                    mode: _viewModel.mode,
                    onChanged: _viewModel.selectMode,
                  ),
                  const SizedBox(height: 16),
                  switch (_viewModel.mode) {
                    InputMode.pullRequest => _PullRequestForm(
                      controller: _linkController,
                      viewModel: _viewModel,
                    ),
                    InputMode.snippet => _SnippetForm(
                      snippetController: _snippetController,
                      fileNameController: _fileNameController,
                      viewModel: _viewModel,
                    ),
                    InputMode.files => _FilesForm(viewModel: _viewModel),
                  },
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _viewModel.canAnalyze && !_viewModel.isAnalyzing
                        ? _analyze
                        : null,
                    icon: const Icon(Icons.search),
                    label: const Text('Analisar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.mode, required this.onChanged});

  final InputMode mode;
  final ValueChanged<InputMode> onChanged;

  @override
  Widget build(BuildContext context) {
    // At phone width the icons push the labels onto two lines.
    final showIcons = MediaQuery.sizeOf(context).width >= 480;
    ButtonSegment<InputMode> segment(
      InputMode value,
      IconData icon,
      String label,
    ) => ButtonSegment(
      value: value,
      icon: showIcons ? Icon(icon) : null,
      label: Text(label, textAlign: TextAlign.center),
    );

    return SegmentedButton<InputMode>(
      showSelectedIcon: false,
      segments: [
        segment(InputMode.pullRequest, Icons.link, 'Link do PR'),
        segment(InputMode.snippet, Icons.code, 'Colar código'),
        segment(InputMode.files, Icons.upload_file, 'Enviar arquivos'),
      ],
      selected: {mode},
      onSelectionChanged: (selection) => onChanged(selection.single),
    );
  }
}

class _PullRequestForm extends StatelessWidget {
  const _PullRequestForm({required this.controller, required this.viewModel});

  final TextEditingController controller;
  final InputViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('link-field'),
          controller: controller,
          onChanged: viewModel.updateLink,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: 'Link do Pull Request',
            hintText: 'https://github.com/dono/repo/pull/123',
            helperText: 'Somente PRs públicos do GitHub.',
            errorText: viewModel.showLinkError
                ? 'Link inválido. Use https://github.com/dono/repo/pull/número'
                : null,
            border: const OutlineInputBorder(),
          ),
        ),
        if (viewModel.pullRequestFailure case final failure?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              failure.message,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}

class _SnippetForm extends StatelessWidget {
  const _SnippetForm({
    required this.snippetController,
    required this.fileNameController,
    required this.viewModel,
  });

  final TextEditingController snippetController;
  final TextEditingController fileNameController;
  final InputViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final tooLarge = viewModel.snippetTooLarge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('file-name-field'),
          controller: fileNameController,
          onChanged: viewModel.updateSnippetFileName,
          decoration: const InputDecoration(
            labelText: 'Nome do arquivo (opcional)',
            hintText: InputViewModel.defaultSnippetFileName,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('snippet-field'),
          controller: snippetController,
          onChanged: viewModel.updateSnippet,
          minLines: 10,
          maxLines: 20,
          keyboardType: TextInputType.multiline,
          autocorrect: false,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontFamilyFallback: ['Roboto Mono', 'Courier New'],
          ),
          decoration: InputDecoration(
            labelText: 'Código',
            alignLabelWithHint: true,
            helperText:
                '${formatBytes(viewModel.snippetBytes)} de '
                '${formatBytes(InputLimits.maxSnippetBytes)}',
            errorText: tooLarge
                ? 'O trecho passou de '
                      '${formatBytes(InputLimits.maxSnippetBytes)}. '
                      'Reduza o código ou envie como arquivos.'
                : null,
            border: const OutlineInputBorder(),
          ),
        ),
      ],
    );
  }
}

class _FilesForm extends StatelessWidget {
  const _FilesForm({required this.viewModel});

  final InputViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final files = viewModel.files;
    final warnings = [
      if (viewModel.tooManyFiles)
        'Limite de ${InputLimits.maxFiles} arquivos ultrapassado. '
            'Remova alguns para continuar.',
      if (viewModel.filesTooLarge)
        'Limite de ${formatBytes(InputLimits.maxTotalFileBytes)} no total '
            'ultrapassado. Remova alguns arquivos para continuar.',
      if (viewModel.pickFailed)
        'Não foi possível ler os arquivos. Tente de novo.',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: viewModel.isPicking ? null : viewModel.pickFiles,
          icon: viewModel.isPicking
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.upload_file),
          label: const Text('Selecionar arquivos'),
        ),
        const SizedBox(height: 8),
        Text(
          'Até ${InputLimits.maxFiles} arquivos de texto e '
          '${formatBytes(InputLimits.maxTotalFileBytes)} no total. '
          'Os arquivos são lidos só no navegador; nada é enviado.',
          style: theme.textTheme.bodySmall,
        ),
        if (files.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            '${viewModel.acceptedFileCount} de ${InputLimits.maxFiles} '
            'arquivos · ${formatBytes(viewModel.totalFileBytes)} de '
            '${formatBytes(InputLimits.maxTotalFileBytes)}',
            style: theme.textTheme.labelLarge,
          ),
        ],
        for (final warning in warnings)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              warning,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        for (var i = 0; i < files.length; i++)
          _FileTile(file: files[i], onRemove: () => viewModel.removeFileAt(i)),
      ],
    );
  }
}

class _FileTile extends StatelessWidget {
  const _FileTile({required this.file, required this.onRemove});

  final UploadedFile file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (icon, subtitle, color) = switch (file) {
      AcceptedFile() => (
        Icons.description_outlined,
        formatBytes(file.sizeInBytes),
        null,
      ),
      RejectedFile(reason: RejectionReason.binary) => (
        Icons.block,
        'Recusado: arquivo binário',
        colors.error,
      ),
      RejectedFile(reason: RejectionReason.tooLarge) => (
        Icons.block,
        'Recusado: maior que '
            '${formatBytes(InputLimits.maxTotalFileBytes)}',
        colors.error,
      ),
    };

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(file.name, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, style: TextStyle(color: color)),
      trailing: IconButton(
        tooltip: 'Remover ${file.name}',
        icon: const Icon(Icons.close),
        onPressed: onRemove,
      ),
    );
  }
}
