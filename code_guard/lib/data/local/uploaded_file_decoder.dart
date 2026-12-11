import 'dart:convert';
import 'dart:typed_data';

import '../../domain/model/uploaded_file.dart';

class UploadedFileDecoder {
  const UploadedFileDecoder();

  static const Set<String> _binaryExtensions = {
    'png',
    'jpg',
    'jpeg',
    'gif',
    'bmp',
    'webp',
    'ico',
    'tif',
    'tiff',
    'heic',
    'zip',
    'gz',
    'tgz',
    'tar',
    'rar',
    '7z',
    'jar',
    'war',
    'apk',
    'aab',
    'ipa',
    'exe',
    'dll',
    'so',
    'dylib',
    'bin',
    'class',
    'o',
    'a',
    'wasm',
    'msi',
    'dmg',
    'pdf',
    'mp3',
    'mp4',
    'mov',
    'wav',
    'ttf',
    'otf',
    'woff',
    'woff2',
  };

  UploadedFile decode({required String name, required Uint8List bytes}) {
    final size = bytes.length;
    if (_binaryExtensions.contains(_extensionOf(name))) {
      return _binary(name, size);
    }

    final String content;
    try {
      // No allowMalformed: a file that is not valid UTF-8 is treated as binary.
      content = utf8.decode(bytes);
    } on FormatException {
      return _binary(name, size);
    }
    // NUL is valid UTF-8 but never shows up in source code.
    if (content.contains('\u0000')) {
      return _binary(name, size);
    }

    return AcceptedFile(name: name, sizeInBytes: size, content: content);
  }

  String _extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) {
      return '';
    }
    return name.substring(dot + 1).toLowerCase();
  }

  RejectedFile _binary(String name, int size) => RejectedFile(
    name: name,
    sizeInBytes: size,
    reason: RejectionReason.binary,
  );
}
