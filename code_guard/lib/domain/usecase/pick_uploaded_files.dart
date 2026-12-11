import '../model/uploaded_file.dart';
import '../repository/uploaded_file_repository.dart';

class PickUploadedFiles {
  const PickUploadedFiles(this._repository);

  final UploadedFileRepository _repository;

  Future<List<UploadedFile>> call() => _repository.pickFiles();
}
