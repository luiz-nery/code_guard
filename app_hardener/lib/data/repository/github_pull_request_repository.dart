import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/model/analysis_failure.dart';
import '../../domain/model/line.dart';
import '../../domain/model/pull_request_data.dart';
import '../../domain/model/pull_request_ref.dart';
import '../../domain/model/result.dart';
import '../../domain/model/unanalyzed_file.dart';
import '../../domain/repository/pull_request_repository.dart';

class GitHubPullRequestRepository implements PullRequestRepository {
  GitHubPullRequestRepository({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<Result<PullRequestData>> fetchPullRequest(PullRequestRef ref) async {
    try {
      final lines = <Line>[];
      final unanalysed = <UnanalyzedFile>[];

      for (var page = 1; ; page++) {
        final uri = Uri.parse(
          'https://api.github.com/repos/${Uri.encodeComponent(ref.owner)}/'
          '${Uri.encodeComponent(ref.repo)}/pulls/${ref.number}/files'
          '?per_page=100&page=$page',
        );
        final response = await _client.get(
          uri,
          headers: const {
            'Accept': 'application/vnd.github+json',
            'X-GitHub-Api-Version': '2022-11-28',
          },
        );

        if (response.statusCode == 404) {
          return const Failure<PullRequestData>(PullRequestNotFound());
        }
        if (response.statusCode == 429) {
          return const Failure<PullRequestData>(RateLimited());
        }
        if (response.statusCode == 0 || response.statusCode >= 500) {
          return const Failure<PullRequestData>(NoConnection());
        }
        if (response.statusCode < 200 || response.statusCode >= 300) {
          return const Failure<PullRequestData>(UnexpectedFailure());
        }

        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is! List) {
          return const Failure<PullRequestData>(UnexpectedFailure());
        }
        if (decoded.isEmpty) break;

        for (final item in decoded) {
          if (item is! Map) continue;
          final name = item['filename'];
          if (name is! String) continue;

          final patch = item['patch'];
          if (patch is! String || patch.isEmpty) {
            unanalysed.add(
              UnanalyzedFile(
                name: name,
                reason: 'Arquivo binário, removido ou trecho não disponível no diff do GitHub.',
              ),
            );
            continue;
          }

          lines.addAll(_linesFromPatch(name, patch));
        }

        if (decoded.length < 100) break;
      }

      return Success(
        PullRequestData(
          lines: List<Line>.unmodifiable(lines),
          unanalyzedFiles: List<UnanalyzedFile>.unmodifiable(unanalysed),
        ),
      );
    } on Object {
      return const Failure<PullRequestData>(NoConnection());
    }
  }

  Iterable<Line> _linesFromPatch(String file, String patch) sync* {
    var newLine = 0;
    final hunk = RegExp(r'^@@[^+]*\+(\d+)(?:,(\d+))? @@');

    for (final raw in const LineSplitter().convert(patch)) {
      final match = hunk.firstMatch(raw);
      if (match != null) {
        newLine = int.tryParse(match.group(1) ?? '') ?? 0;
        continue;
      }
      if (newLine == 0) continue;

      if (raw.startsWith('+') && !raw.startsWith('+++')) {
        yield Line(file: file, number: newLine, text: raw.substring(1));
        newLine++;
      } else if (raw.startsWith('-') && !raw.startsWith('---')) {
        // Linha removida não pertence ao conteúdo atual analisado.
      } else if (raw.startsWith(' ')) {
        newLine++;
      }
    }
  }
}
