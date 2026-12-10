import '../model/uploaded_file.dart';

abstract interface class UploadedFileRepository {
  /// Opens the browser file picker. Returns an empty list when the user
  /// cancels. Files are read locally and never leave the browser.
  Future<List<UploadedFile>> pickFiles();
}
