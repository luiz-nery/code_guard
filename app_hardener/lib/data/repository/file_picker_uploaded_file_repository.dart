import 'package:file_picker/file_picker.dart';

import '../../domain/model/input_limits.dart';
import '../../domain/model/uploaded_file.dart';
import '../../domain/repository/uploaded_file_repository.dart';
import '../local/uploaded_file_decoder.dart';

class FilePickerUploadedFileRepository implements UploadedFileRepository {
  const FilePickerUploadedFileRepository({
    this.decoder = const UploadedFileDecoder(),
  });

  final UploadedFileDecoder decoder;

  @override
  Future<List<UploadedFile>> pickFiles() async {
    final picked = await FilePicker.pickFiles();
    return [for (final file in picked) await _read(file)];
  }

  Future<UploadedFile> _read(PlatformFile file) async {
    final size = file.lengthSync() ?? await file.length();
    // Skip reading a file that alone breaks the total limit, so a huge file
    // never gets loaded into the tab's memory.
    if (size != null && size > InputLimits.maxTotalFileBytes) {
      return RejectedFile(
        name: file.name,
        sizeInBytes: size,
        reason: RejectionReason.tooLarge,
      );
    }
    return decoder.decode(name: file.name, bytes: await file.readAsBytes());
  }
}
