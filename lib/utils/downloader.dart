// Cross-platform downloader facade
// Uses conditional import to select the right implementation at build time.

import 'download_io.dart' if (dart.library.html) 'download_web.dart' as impl;
import 'dart:typed_data';

Future<String> saveFile(Uint8List bytes, String filename) {
  return impl.save(bytes, filename);
}
