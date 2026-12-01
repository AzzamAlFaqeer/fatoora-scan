import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Copies a picked photo into the app's private storage and returns its new
/// path, so the receipt keeps its image after the picker temp file is gone.
Future<String> keepReceiptPhoto(String sourcePath) async {
  final dir = await getApplicationDocumentsDirectory();
  final photos = Directory(p.join(dir.path, 'receipt_photos'));
  await photos.create(recursive: true);
  final ext = p.extension(sourcePath);
  final dest = p.join(photos.path, '${DateTime.now().microsecondsSinceEpoch}$ext');
  await File(sourcePath).copy(dest);
  return dest;
}

/// Deletes a kept photo. Bundled sample assets are not files, they stay.
Future<void> deleteReceiptPhoto(String? path) async {
  if (path == null || path.startsWith('assets/')) return;
  final f = File(path);
  if (await f.exists()) await f.delete();
}
