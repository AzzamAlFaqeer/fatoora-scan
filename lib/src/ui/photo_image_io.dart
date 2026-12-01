import 'dart:io';

import 'package:material_ui/material_ui.dart';

Widget _placeholder(double? height) => Container(
      height: height,
      color: const Color(0x11000000),
      child: const Center(child: Icon(Icons.broken_image_outlined)),
    );

Widget receiptImage(String path, {double? height}) {
  if (path.startsWith('assets/')) {
    return Image.asset(path,
        height: height,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _placeholder(height));
  }
  return Image.file(File(path),
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => _placeholder(height));
}
