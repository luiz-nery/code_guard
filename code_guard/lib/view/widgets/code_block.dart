import 'package:material_ui/material_ui.dart';

class CodeBlock extends StatelessWidget {
  const CodeBlock({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: SelectableText(
        text,
        style: const TextStyle(
          fontFamily: 'monospace',
          fontFamilyFallback: ['Roboto Mono', 'Courier New'],
          height: 1.45,
        ),
      ),
    );
  }
}
