# فاتورة سكان · Fatoora Scan

Flutter app that reads receipts and invoices (Arabic and English) from a photo, extracts the merchant, date, items, subtotal, **15% VAT** and total, suggests an expense category, and **keeps the receipt photo with the saved receipt** so you can check the original at any time. Each receipt is classified as a **purchase, sale or return (refund)**: the history filters by type, returns subtract in the monthly summary and VAT totals, and the type is exported in the CSV. Saved receipts stay editable. Keeps a history, shows a monthly summary and exports CSV.

Everything runs on the phone. No server, no account, no paid service, no analytics. The Android release build does not even request the INTERNET permission.

## Demo

[Silent demo video (mp4)](docs/fatoora-demo.mp4), 0.7 MB. Screen recording of the app with synthetic demo data, not recorded on a physical phone.

Not covered by the video: the camera, which is Android-only and does not run in the web demo (the sample-receipt button is used), and OCR on real printed or thermal receipts, which is not verified. OCR can misread, so every scan opens a review screen.

## Screenshots

From the **web demo build** (`flutter build web`) with the built-in synthetic receipts - not from a phone. On the web demo the camera does not run (that path is Android-only), so "scan" here uses the sample-receipt button. Everything else is the real app UI.

| | | |
|---|---|---|
| ![Empty history](docs/screenshots/01-empty-history.png) | ![Scan options](docs/screenshots/02-scan-sheet.png) | ![Review after scan](docs/screenshots/03-review-cafe.png) |
| 1. Empty history | 2. Scan options (web demo note) | 3. Review after scanning a sample |
| ![Doubt flag](docs/screenshots/04-review-flag.png) | ![History](docs/screenshots/05-history.png) | ![Receipt detail](docs/screenshots/06-detail.png) |
| 4. Doubt flag: VAT estimated, not read | 5. History after saving (flag icon on the pharmacy receipt) | 6. Receipt detail |
| ![Monthly summary](docs/screenshots/07-summary-ar.png) | ![English](docs/screenshots/08-summary-english.png) | ![CSV export](docs/screenshots/09-csv-export.png) |
| 7. Monthly summary (Arabic) | 8. Same screen in English | 9. CSV export (the share sheet appears on the phone) |
| ![Menu](docs/screenshots/10-menu.png) | ![Delete all confirm](docs/screenshots/11-delete-confirm.png) | ![Deleted](docs/screenshots/12-deleted.png) |
| 10. Menu | 11. Delete-all confirmation | 12. After delete-all |
| ![Invoice type](docs/screenshots/13-review-type.png) | ![Kept photo](docs/screenshots/14-detail-photo.png) | ![Filter by type](docs/screenshots/15-history-type-filter.png) |
| 13. Review: invoice type (purchase / sale / return) | 14. Receipt detail with the kept photo, edit and delete | 15. History filtered to returns only |
| ![Return in summary](docs/screenshots/16-summary-refund.png) | | |
| 16. March summary: the 69.00 return subtracts from the 92.00 purchase (net 23.00, VAT 3.00) | | |

## How the "AI" works, and what it costs

| Step | Technique | Where | Cost |
|---|---|---|---|
| Read text from the photo | Tesseract 4 (LSTM) via `tesseract_ocr`, Arabic + English "fast" data bundled in `assets/tessdata` | on the phone | free |
| Find merchant, date, items, VAT number, subtotal, VAT, total | rule-based parser (`lib/src/domain/receipt_parser.dart`) | on the phone | free |
| Check the result | subtotal + VAT = total and VAT = 15% of subtotal, items add up | on the phone | free |
| Suggest a category | keyword classifier (Arabic and English) that learns from your corrections per merchant | on the phone | free |

Why not Google ML Kit: its text recognition supports Latin, Chinese, Devanagari, Japanese and Korean scripts, not Arabic (https://developers.google.com/ml-kit/vision/text-recognition/v2).

Why no cloud LLM: sending receipts (shops, items, spending habits) to a third party is a privacy leak and free tiers usually need a key or card. It is left out on purpose.

## Be honest about accuracy

- OCR can misread. So every scan opens a **review screen**; nothing is saved until you confirm.
- The parser **never hides a doubt**. It raises warnings: VAT estimated (total only), numbers do not add up, items do not add up, total not found, date or merchant not read, VAT number of unusual shape. When two of subtotal/VAT/total agree and the third looks misread, it corrects the third **and still warns**.
- Hijri dates are not guessed: the date is left for you to fill in.

### What is verified

- 83 automated tests (parser, categorizer, CSV, monthly summary, invoice types, photo paths, SQLite store including the v1 to v2 migration, widgets). `flutter analyze` clean.
- The parser is tested on **real Tesseract output**: `tool/ocr_eval.sh` renders synthetic receipt images (clean and "photo": blur, noise, rotation), runs desktop Tesseract 4 with the same `ara`+`eng` data, and stores the text in `test/fixtures/ocr/`. Eight images: merchant, date, VAT number and the three amounts came out right in all eight after parsing; the two images with real OCR damage (a lost decimal point, a swapped line) were flagged, not silently accepted. This says nothing about real receipts: the images are synthetic and cleanly rendered.
- The web demo was driven in a browser (scan sample, review, save, history, summary, language switch, no console errors).

### What is NOT verified

- OCR quality on a real phone with real printed or thermal receipts. Expect Arabic to be weaker than English, and crumpled or dim photos to need manual fixes.
- The Android APK build, camera and gallery on a device, the CSV share sheet, and the Tesseract plugin on Android. The CI `apk` job builds the APK; read its result.
- iOS (not configured).

## Run

```
flutter pub get
flutter run            # Android device or emulator
flutter test           # needs libsqlite3 for the store tests (apt install libsqlite3-dev)
flutter build web      # demo build: sample receipts only, no camera, no database
```

`tool/make_samples.py` + `tool/ocr_eval.sh` regenerate the synthetic samples and OCR fixtures (needs Pillow with raqm, tesseract 4.x, Noto fonts).

## Layout

- `lib/src/domain`: money (integer halalas), models, text normalizer, parser, categorizer, CSV, monthly summary. Pure Dart.
- `lib/src/data`: `ReceiptStore` (SQLite on device, memory for tests and web), synthetic samples. `lib/src/photo_store.dart` copies kept photos into the app's private storage (no-op on the web).
- `lib/src/ocr`: `OcrEngine` interface; Tesseract and sample engines.
- `lib/src/ui`: screens, Arabic first, English toggle.

## Privacy and data

Receipts, their kept photos, OCR text and learned categories stay on the device: rows in a local SQLite database, photos in the app's private storage. "Delete all data" in the menu wipes both the rows and the photos. Deleting one receipt removes its photo too. CSV export uses the system share sheet; the file goes where you choose. CSV is UTF-8 with BOM (Excel shows Arabic) and neutralises cells that start with `= + - @`.

All sample receipts, merchants and VAT numbers in this repo are invented.

## Licenses

Tesseract and the `tessdata_fast` language data are Apache-2.0.


Stack: Flutter (Dart), runs on Android and the web.
