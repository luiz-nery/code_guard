import 'dart:convert';
import 'dart:async';

import 'package:http/http.dart' as http;

import '../../domain/model/analysis_failure.dart';
import '../../domain/model/line.dart';
import '../../domain/model/pull_request_ref.dart';
import '../../domain/model/pull_request_result.dart';
import '../../domain/model/result.dart';
import '../../domain/repository/pull_request_repository.dart';
import '../mapper/patch_mapper.dart';
import '../remote/github_api.dart';
import '../remote/pull_request_file_dto.dart';

class PullRequestFilePolicy {
  const PullRequestFilePolicy();

  static const Set<String> lockfiles = {
    'pubspec.lock',
    'package-lock.json',
    'yarn.lock',
    'pnpm-lock.yaml',
    'podfile.lock',
    'cargo.lock',
    'poetry.lock',
  };

  static const Set<String> imageExtensions = {
    '.png',
    '.jpg',
    '.jpeg',
    '.gif',
    '.bmp',
    '.webp',
    '.svg',
    '.ico',
    '.tiff',
    '.tif',
    '.avif',
    '.heic',
    '.heif',
  };

  static const Set<String> fontExtensions = {
    '.ttf',
    '.otf',
    '.woff',
    '.woff2',
    '.eot',
  };

  String? exclusionReason(PullRequestFileDto file) {
    final filename = file.filename;
    final lower = filename.toLowerCase();
    final basename = lower.split('/').last;

    if (file.status == 'removed') {
      return 'Arquivo removido.';
    }
    if (lockfiles.contains(basename)) {
      return 'Lockfile não é analisado.';
    }
    if (imageExtensions.any((extension) => lower.endsWith(extension))) {
      return 'Arquivo de imagem não é analisado.';
    }
    if (fontExtensions.any((extension) => lower.endsWith(extension))) {
      return 'Arquivo de fonte não é analisado.';
    }
    if (lower.endsWith('.min.js') || lower.endsWith('.min.css')) {
      return 'Arquivo minificado não é analisado.';
    }
    if (file.patch == null || file.patch!.isEmpty) {
      return 'Patch ausente.';
    }
    return null;
  }
}

class PullRequestRepositoryImpl implements PullRequestRepository {
  const PullRequestRepositoryImpl({
    this.api = const GitHubApi(),
    this.patchMapper = const PatchMapper(),
    this.filePolicy = const PullRequestFilePolicy(),
  });

  static const int maxFiles = 100;
  static const int maxPatchBytes = 1024 * 1024;

  final GitHubApi api;
  final PatchMapper patchMapper;
  final PullRequestFilePolicy filePolicy;

  @override
  Future<Result<PullRequestResult>> fetch(PullRequestRef ref) async {
    try {
      final response = await api.fetchFiles(ref);
      if (response.statusCode == 404) {
        return const Failure(PullRequestNotFound());
      }
      if (response.statusCode == 429) {
        return Failure(
          RateLimited(resetTime: _rateResetTime(response.headers)),
        );
      }
      if (response.statusCode == 403 &&
          _header(response.headers, 'x-ratelimit-remaining')?.trim() == '0') {
        return Failure(
          RateLimited(resetTime: _rateResetTime(response.headers)),
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return Failure(UnexpectedFailure(response.statusCode));
      }

      if (_hasNextPage(response.headers)) {
        return const Failure(LimitExceeded());
      }

      dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        return const Failure(UnexpectedFailure());
      }
      if (decoded is! List) {
        return const Failure(UnexpectedFailure());
      }
      if (decoded.length > maxFiles) {
        return const Failure(LimitExceeded());
      }

      final dtos = <PullRequestFileDto>[];
      int patchBytes = 0;
      for (final item in decoded) {
        if (item is! Map) {
          return const Failure(UnexpectedFailure());
        }
        try {
          final dto = PullRequestFileDto.fromJson(
            item.map((key, value) => MapEntry(key.toString(), value)),
          );
          dtos.add(dto);
          if (dto.patch != null) {
            patchBytes += utf8.encode(dto.patch!).length;
            if (patchBytes > maxPatchBytes) {
              return const Failure(LimitExceeded());
            }
          }
        } on FormatException {
          return const Failure(UnexpectedFailure());
        }
      }

      final lines = <Line>[];
      final unanalyzedFiles = <UnanalyzedFile>[];
      for (final dto in dtos) {
        final reason = filePolicy.exclusionReason(dto);
        if (reason != null) {
          unanalyzedFiles.add(
            UnanalyzedFile(filename: dto.filename, reason: reason),
          );
          continue;
        }
        lines.addAll(patchMapper.map(file: dto.filename, patch: dto.patch));
      }

      return Success(
        PullRequestResult(
          lines: List<Line>.unmodifiable(lines),
          unanalyzedFiles: List<UnanalyzedFile>.unmodifiable(unanalyzedFiles),
        ),
      );
    } on TimeoutException {
      return const Failure(NoConnection());
    } on http.ClientException {
      return const Failure(NoConnection());
    } on Object {
      return const Failure(UnexpectedFailure());
    }
  }

  @override
  Future<Result<PullRequestResult>> fetchFiles(PullRequestRef ref) =>
      fetch(ref);

  @override
  Future<Result<PullRequestResult>> getFiles(PullRequestRef ref) => fetch(ref);

  Future<Result<PullRequestResult>> call(PullRequestRef ref) => fetch(ref);

  bool _hasNextPage(Map<String, String> headers) {
    final link = _header(headers, 'link');
    return link != null &&
        link
            .split(',')
            .any(
              (part) =>
                  part.contains('rel="next"') || part.contains('rel=next'),
            );
  }

  String? _header(Map<String, String> headers, String name) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == name) return entry.value;
    }
    return null;
  }

  String? _rateResetTime(Map<String, String> headers) {
    final reset = _header(headers, 'x-ratelimit-reset');
    final seconds = reset == null ? null : int.tryParse(reset);
    if (seconds == null || seconds <= 0) return null;

    DateTime date;
    try {
      date = DateTime.fromMillisecondsSinceEpoch(
        seconds * 1000,
        isUtc: true,
      ).toLocal();
    } on Object {
      return null;
    }
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
