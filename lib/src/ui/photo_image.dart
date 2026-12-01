import 'package:material_ui/material_ui.dart';

import 'photo_image_io.dart' if (dart.library.html) 'photo_image_web.dart' as impl;

/// Shows a kept receipt photo: a bundled asset for the built-in samples, a
/// file from the app's private storage otherwise.
Widget receiptImage(String path, {double? height}) =>
    impl.receiptImage(path, height: height);
