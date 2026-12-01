// Kept receipt photos live in the app's private storage. The web build has
// no file system access, so there the picker path is kept as-is.
export 'photo_store_io.dart' if (dart.library.html) 'photo_store_web.dart';
