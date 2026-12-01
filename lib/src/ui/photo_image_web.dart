import 'package:material_ui/material_ui.dart';

Widget receiptImage(String path, {double? height}) {
  if (path.startsWith('assets/')) {
    return Image.asset(path, height: height, fit: BoxFit.contain);
  }
  return Image.network(path, height: height, fit: BoxFit.contain);
}
