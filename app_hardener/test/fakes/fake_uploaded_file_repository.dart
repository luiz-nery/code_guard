import 'dart:async';

import 'package:app_hardener/domain/model/uploaded_file.dart';
import 'package:app_hardener/domain/repository/uploaded_file_repository.dart';

class FakeUploadedFileRepository implements UploadedFileRepository {
  FakeUploadedFileRepository([this.next = const []]);

  List<UploadedFile> next;
  Completer<List<UploadedFile>>? pending;
  Object? error;

  @override
  Future<List<UploadedFile>> pickFiles() {
    if (error case final error?) return Future.error(error);
    if (pending case final pending?) return pending.future;
    return Future.value(next);
  }
}

AcceptedFile textFile(String name, String content, {int? size}) => AcceptedFile(
  name: name,
  sizeInBytes: size ?? content.length,
  content: content,
);

RejectedFile binaryFile(String name) =>
    RejectedFile(name: name, sizeInBytes: 10, reason: RejectionReason.binary);
