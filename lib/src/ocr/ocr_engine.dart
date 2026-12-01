import 'package:tesseract_ocr/ocr_engine_config.dart';
import 'package:tesseract_ocr/tesseract_ocr.dart';

import '../data/samples.dart';

/// Turns a picture of a receipt into text. Everything runs on the device.
abstract class OcrEngine {
  Future<String> recognize(String imagePath);
}

/// Tesseract 4 with the bundled Arabic and English data (assets/tessdata).
/// Offline: the image never leaves the phone.
class TesseractOcrEngine implements OcrEngine {
  const TesseractOcrEngine();

  @override
  Future<String> recognize(String imagePath) {
    return TesseractOcr.extractText(
      imagePath,
      config: OCRConfig(
        language: 'ara+eng',
        engine: OCREngine.tesseract,
        // 4 = one column of text of variable sizes, which suits receipts.
        options: {TesseractConfig.pageSegMode: PageSegmentationMode.singleColumn},
      ),
    );
  }
}

/// Returns a built-in synthetic receipt instead of reading the image. Used for
/// the web demo and in tests.
class SampleOcrEngine implements OcrEngine {
  SampleOcrEngine([this.sample = sampleCafeAr]);

  final SampleReceipt sample;

  @override
  Future<String> recognize(String imagePath) async => sample.text;
}
