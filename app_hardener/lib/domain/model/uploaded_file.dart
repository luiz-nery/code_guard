sealed class UploadedFile {
  const UploadedFile({required this.name, required this.sizeInBytes});

  final String name;
  final int sizeInBytes;
}

final class AcceptedFile extends UploadedFile {
  const AcceptedFile({
    required super.name,
    required super.sizeInBytes,
    required this.content,
  });

  final String content;
}

enum RejectionReason { binary, tooLarge }

final class RejectedFile extends UploadedFile {
  const RejectedFile({
    required super.name,
    required super.sizeInBytes,
    required this.reason,
  });

  final RejectionReason reason;
}
