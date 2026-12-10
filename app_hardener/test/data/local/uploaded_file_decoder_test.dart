import 'dart:convert';
import 'dart:typed_data';

import 'package:app_hardener/data/local/uploaded_file_decoder.dart';
import 'package:app_hardener/domain/model/uploaded_file.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const decoder = UploadedFileDecoder();

  UploadedFile decode(String name, List<int> bytes) =>
      decoder.decode(name: name, bytes: Uint8List.fromList(bytes));

  test('accepts UTF-8 text', () {
    final bytes = utf8.encode('final título = "ção";\n');
    final file = decode('main.dart', bytes);

    expect(file, isA<AcceptedFile>());
    expect((file as AcceptedFile).content, 'final título = "ção";\n');
    expect(file.sizeInBytes, bytes.length);
  });

  test('accepts files without extension, like Dockerfile', () {
    expect(decode('Dockerfile', utf8.encode('FROM dart')), isA<AcceptedFile>());
  });

  test('accepts SVG as text, since it may hide secrets or scripts', () {
    expect(decode('icon.svg', utf8.encode('<svg></svg>')), isA<AcceptedFile>());
  });

  test('rejects bytes that are not valid UTF-8 as binary', () {
    final file = decode('data.txt', [0x66, 0xFF, 0xFE, 0x00]);

    expect(file, isA<RejectedFile>());
    expect((file as RejectedFile).reason, RejectionReason.binary);
  });

  test('rejects text containing NUL as binary', () {
    expect(decode('blob.txt', [0x61, 0x00, 0x62]), isA<RejectedFile>());
  });

  test('rejects images, archives and executables by extension', () {
    for (final name in ['logo.PNG', 'photo.jpg', 'project.zip', 'app.exe']) {
      final file = decode(name, utf8.encode('looks like text'));
      expect(file, isA<RejectedFile>(), reason: name);
    }
  });
}
