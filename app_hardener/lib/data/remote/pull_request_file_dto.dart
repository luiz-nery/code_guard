class PullRequestFileDto {
  const PullRequestFileDto({
    required this.filename,
    required this.status,
    required this.changes,
    required this.patch,
  });

  final String filename;
  final String status;
  final int changes;
  final String? patch;

  factory PullRequestFileDto.fromJson(Map<String, dynamic> json) {
    final filename = json['filename'];
    final status = json['status'];
    final changes = json['changes'];
    final patch = json['patch'];

    if (filename is! String || filename.trim().isEmpty) {
      throw const FormatException('The GitHub filename is invalid.');
    }

    return PullRequestFileDto(
      filename: filename,
      status: status is String ? status : '',
      changes: changes is int
          ? changes
          : changes is String
          ? int.tryParse(changes) ?? 0
          : 0,
      patch: patch is String ? patch : null,
    );
  }
}
