import 'ocr_engine.dart';

/// Not available outside the browser.
class WebOcrEngine implements OcrEngine {
  const WebOcrEngine();

  @override
  Future<String> recognize(String imagePath) =>
      Future.error(UnsupportedError('Web OCR runs in the browser only'));
}
