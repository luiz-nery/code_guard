import 'package:flutter/material.dart';

import '../../domain/model/finding.dart';
import 'code_block.dart';
import 'severity_badge.dart';

class FindingListItem extends StatelessWidget {
  const FindingListItem({super.key, required this.finding, this.onTap});

  final Finding finding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  SeverityBadge(severity: finding.rule.severity),
                  Text(
                    finding.rule.title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${finding.file}:${finding.line}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
              const SizedBox(height: 8),
              CodeBlock(text: finding.maskedSnippet),
            ],
          ),
        ),
      ),
    );
  }
}
