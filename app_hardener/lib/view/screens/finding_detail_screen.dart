import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/model/finding.dart';
import '../widgets/code_block.dart';
import '../widgets/severity_badge.dart';

class FindingDetailScreen extends StatelessWidget {
  const FindingDetailScreen({super.key, required this.finding});

  final Finding finding;

  @override
  Widget build(BuildContext context) {
    final cweNumber = RegExp(r'(\d+)').firstMatch(finding.rule.cwe)?.group(1);

    return Scaffold(
      appBar: AppBar(title: const Text('Detalhe do achado')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  finding.rule.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SeverityBadge(severity: finding.rule.severity),
                    Chip(label: Text('Regra ${finding.rule.id}')),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${finding.file}:${finding.line}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 12),
                CodeBlock(text: finding.maskedSnippet),
                const SizedBox(height: 20),
                Text(
                  'Descrição',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(finding.rule.description),
                const SizedBox(height: 16),
                Text(
                  'Recomendação',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(finding.rule.recommendation),
                const SizedBox(height: 16),
                Text('CWE', style: Theme.of(context).textTheme.titleMedium),
                if (cweNumber != null)
                  TextButton(
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://cwe.mitre.org/data/definitions/$cweNumber.html',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Text('${finding.rule.cwe} — abrir no MITRE'),
                  )
                else
                  Text(finding.rule.cwe),
                Text('OWASP', style: Theme.of(context).textTheme.titleMedium),
                Text(finding.rule.owasp),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
