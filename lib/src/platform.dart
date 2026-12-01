import 'dart:convert';

import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

/// Camera or gallery. Returns the image path, or null when the user cancels.
/// The picture is downscaled: Tesseract does not need more than ~2000 px and
/// big photos make it slow.
Future<String?> pickReceiptImage({required bool camera}) async {
  final picked = await ImagePicker().pickImage(
    source: camera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 2000,
    imageQuality: 92,
  );
  return picked?.path;
}

/// Hands the CSV to the system share sheet (save to Files, Drive, email...).
/// The file is created by the share sheet, nothing is uploaded by the app.
Future<void> shareCsv(String filename, String csv) async {
  final bytes = utf8.encode(csv);
  await SharePlus.instance.share(ShareParams(
    files: [XFile.fromData(bytes, mimeType: 'text/csv', name: filename)],
    fileNameOverrides: [filename],
  ));
}
