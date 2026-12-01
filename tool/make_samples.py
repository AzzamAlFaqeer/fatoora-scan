#!/usr/bin/env python3
"""Render synthetic receipt images (invented merchants and tax numbers).

Needs Pillow with raqm and the Noto Sans Arabic / Noto Sans fonts. Writes
samples/<id>.png (clean) and samples/<id>-photo.jpg (slightly rotated, blurred,
noisy, to imitate a phone photo). Used to measure the OCR + parser pipeline
with desktop Tesseract; see tool/ocr_eval.sh.
"""
import random
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, PAD, SIZE = 640, 30, 28
AR = '/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf'
EN = '/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf'

# (id, language, lines). A line is ('c', text) centered, ('r', text) one side,
# or ('kv', label, amount) label on the reading side, amount on the other.
RECEIPTS = {
    'cafe-ar': ('ar', [
        ('c', 'مقهى النخيل الذهبي'), ('c', 'فاتورة ضريبية مبسطة'),
        ('r', 'الرقم الضريبي: 300123456700003'), ('r', 'التاريخ: 2026/03/15  14:32'),
        ('kv', 'لاتيه × 2', '30.00'), ('kv', 'كرواسان', '12.00'),
        ('kv', 'كيك الشوكولاتة', '18.00'),
        ('kv', 'المجموع قبل الضريبة', '60.00'),
        ('kv', 'ضريبة القيمة المضافة 15%', '9.00'),
        ('kv', 'الإجمالي شامل الضريبة', '69.00'), ('c', 'شكراً لزيارتكم'),
    ]),
    'grocery-ar': ('ar', [
        ('c', 'بقالة الواحة'), ('c', 'فاتورة ضريبية'),
        ('r', 'الرقم الضريبي 300222333400003'), ('r', 'التاريخ 12/04/2026'),
        ('kv', 'أرز بسمتي', '38.00'), ('kv', 'حليب طازج × 3', '13.50'),
        ('kv', 'خبز', '4.00'), ('kv', 'تمر', '24.50'),
        ('kv', 'الإجمالي قبل الضريبة', '80.00'),
        ('kv', 'ضريبة القيمة المضافة', '12.00'),
        ('kv', 'الإجمالي شامل الضريبة', '92.00'),
    ]),
    'fuel-ar': ('ar', [
        ('c', 'محطة الطريق السريع للوقود'), ('c', 'فاتورة ضريبية'),
        ('r', 'الرقم الضريبي 300555000100003'), ('r', 'التاريخ 2026-03-28'),
        ('kv', 'بنزين ٩١', '80.00'), ('kv', 'الضريبة', '12.00'),
        ('kv', 'الإجمالي', '92.00'),
    ]),
    'market-en': ('en', [
        ('c', 'FRESH BASKET MARKET'), ('c', 'Tax Invoice'),
        ('r', 'VAT No: 300987654300003'), ('r', 'Date: 02/04/2026 18:05'),
        ('kv', 'Rice 5kg', '45.00'), ('kv', 'Milk 2 x 7.50', '15.00'),
        ('kv', 'Eggs tray', '18.50'), ('kv', 'Dates 1kg', '32.00'),
        ('kv', 'Olive oil 1L', '59.50'),
        ('kv', 'Subtotal', '170.00'), ('kv', 'VAT 15%', '25.50'),
        ('kv', 'Total (SAR)', '195.50'), ('c', 'Thank you'),
    ]),
    'pharmacy-en': ('en', [
        ('c', 'Green Leaf Pharmacy'), ('c', 'Receipt'), ('r', '12 Mar 2026'),
        ('kv', 'Vitamin C tablets', '30.00'), ('kv', 'Hand cream', '20.00'),
        ('kv', 'Total', '57.50'),
    ]),
}


def render(lang, lines):
    font = ImageFont.truetype(AR if lang == 'ar' else EN, SIZE)
    rtl = lang == 'ar'
    h = PAD * 2 + len(lines) * (SIZE + 22)
    img = Image.new('L', (W, h), 255)
    d = ImageDraw.Draw(img)
    y = PAD
    for ln in lines:
        kw = dict(font=font, fill=0, language='ar' if rtl else 'en')

        def txt(s):
            # A line's base direction follows its language; Latin runs inside
            # an Arabic line are reordered by raqm.
            return dict(direction='rtl' if rtl else 'ltr')

        if ln[0] == 'c':
            w = d.textlength(ln[1], font=font, direction='rtl' if rtl else 'ltr')
            d.text(((W - w) / 2, y), ln[1], direction='rtl' if rtl else 'ltr', **kw)
        elif ln[0] == 'r':
            w = d.textlength(ln[1], font=font, direction='rtl' if rtl else 'ltr')
            x = W - PAD - w if rtl else PAD
            d.text((x, y), ln[1], direction='rtl' if rtl else 'ltr', **kw)
        else:
            label, amt = ln[1], ln[2]
            wl = d.textlength(label, font=font, direction='rtl' if rtl else 'ltr')
            wa = d.textlength(amt, font=font, direction='ltr')
            if rtl:
                d.text((W - PAD - wl, y), label, direction='rtl', **kw)
                d.text((PAD, y), amt, direction='ltr', **kw)
            else:
                d.text((PAD, y), label, direction='ltr', **kw)
                d.text((W - PAD - wa, y), amt, direction='ltr', **kw)
        y += SIZE + 22
    return img


def photo(img, seed):
    rnd = random.Random(seed)
    big = Image.new('L', (img.width + 120, img.height + 120), 235)
    big.paste(img, (60, 60))
    big = big.rotate(rnd.uniform(-1.8, 1.8), resample=Image.BICUBIC, fillcolor=225)
    big = big.filter(ImageFilter.GaussianBlur(0.9))
    px = big.load()
    for _ in range(big.width * big.height // 12):
        x, yy = rnd.randrange(big.width), rnd.randrange(big.height)
        px[x, yy] = max(0, min(255, px[x, yy] + rnd.randint(-40, 40)))
    return big.resize((int(big.width * 0.8), int(big.height * 0.8)), Image.BILINEAR)


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'samples'
    for i, (name, (lang, lines)) in enumerate(RECEIPTS.items()):
        img = render(lang, lines)
        img.save(f'{out}/{name}.png')
        photo(img, i).convert('RGB').save(f'{out}/{name}-photo.jpg', quality=70)
        print('wrote', name)
