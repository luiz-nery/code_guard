import 'package:app_hardener/domain/usecase/pick_uploaded_files.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_uploaded_file_repository.dart';

void main() {
  test('returns the files picked by the repository', () async {
    final files = [textFile('a.dart', 'x'), binaryFile('logo.png')];
    final pick = PickUploadedFiles(FakeUploadedFileRepository(files));

    expect(await pick(), files);
  });
}
