import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'src/app.dart';
import 'src/app_state.dart';
import 'src/data/receipt_store.dart';
import 'src/data/sqlite_store.dart';
import 'src/ocr/ocr_engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The web build is a demo: no database and no OCR there.
  final ReceiptStore store = kIsWeb
      ? MemoryReceiptStore()
      : await SqliteReceiptStore.open(
          databaseFactory, p.join(await getDatabasesPath(), 'fatoora.db'));
  final state = AppState(
    store: store,
    ocr: kIsWeb ? SampleOcrEngine() : const TesseractOcrEngine(),
  );
  runApp(FatooraApp(state: state));
  await state.load();
}
