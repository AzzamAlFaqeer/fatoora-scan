import 'dart:js_interop';

import 'ocr_engine.dart';

@JS('fatooraOcr')
external JSPromise<JSString> _fatooraOcr(JSString url);

/// Tesseract in the browser (tesseract.js, loaded by web/ocr.js). The image
/// stays on the device; only the engine code is downloaded.
class WebOcrEngine implements OcrEngine {
  const WebOcrEngine();

  @override
  Future<String> recognize(String imagePath) async {
    final text = await _fatooraOcr(imagePath.toJS).toDart;
    return text.toDart;
  }
}
