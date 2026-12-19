import 'dart:typed_data';

import 'file_output_io.dart'
    if (dart.library.js_interop) 'file_output_web.dart'
    as impl;

/// 만든 파일을 내보낸다. 웹은 내려받기, Android는 공유(메일 첨부 등).
Future<void> deliverFile(Uint8List bytes, String fileName, String mimeType) =>
    impl.deliverFile(bytes, fileName, mimeType);
