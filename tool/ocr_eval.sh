#!/usr/bin/env bash
# Regenerates the OCR fixtures: renders the synthetic receipts, runs desktop
# Tesseract 4 (the same engine and the same ara/eng "fast" data the app
# bundles) and stores the raw text in test/fixtures/ocr/. The parser tests read
# those files, so the tests exercise real OCR errors, not hand-typed text.
# Needs: python3 + Pillow (raqm), tesseract 4.x, fonts-noto.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 tool/make_samples.py samples
mkdir -p test/fixtures/ocr
for img in samples/*.png samples/*.jpg; do
  name=$(basename "$img"); name=${name%.*}
  tesseract "$img" - -l ara+eng --tessdata-dir assets/tessdata --psm 4 2>/dev/null \
    | sed '/^$/d' > "test/fixtures/ocr/$name.txt"
  echo "ocr $name"
done
