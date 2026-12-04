import sys
from PIL import Image, ImageDraw, ImageFont
W,PAD=900,50
AR='/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf'
ARB='/usr/share/fonts/truetype/noto/NotoSansArabic-Bold.ttf'
def render(lines,out):
    fs={'big':ImageFont.truetype(ARB,64),'n':ImageFont.truetype(AR,42),'b':ImageFont.truetype(ARB,46)}
    h=PAD*2+sum(int(fs[l[0]].size*1.9) for l in lines)
    img=Image.new('L',(W,h),255); d=ImageDraw.Draw(img); y=PAD
    for l in lines:
        k=l[0]; f=fs[k]; kw=dict(font=f,fill=0,language='ar')
        if k=='big' or l[1]=='c':
            pass
        if len(l)==2:
            w=d.textlength(l[1],font=f,direction='rtl'); d.text(((W-w)/2,y),l[1],direction='rtl',**kw)
        else:
            wl=d.textlength(l[1],font=f,direction='rtl')
            d.text((W-PAD-wl,y),l[1],direction='rtl',**kw); d.text((PAD,y),l[2],direction='ltr',**kw)
        y+=int(f.size*1.9)
    img.save(out)
cafe=[('big','مقهى النخيل الذهبي'),('n','فاتورة ضريبية مبسطة'),
('n','الرقم الضريبي: 300123456700003'),('n','التاريخ: 2026-03-15'),
('n','لاتيه','30.00'),('n','كرواسان','12.00'),('n','كيك الشوكولاتة','18.00'),
('n','المجموع قبل الضريبة','60.00'),('n','ضريبة القيمة المضافة','9.00'),
('b','الإجمالي','69.00'),('n','شكراً لزيارتكم')]
groc=[('big','بقالة الواحة'),('n','فاتورة ضريبية'),
('n','الرقم الضريبي: 300222333400003'),('n','التاريخ: 2026-04-12'),
('n','أرز بسمتي','38.00'),('n','حليب طازج','13.50'),('n','خبز','4.00'),('n','تمر','24.50'),
('n','المجموع قبل الضريبة','80.00'),('n','ضريبة القيمة المضافة','12.00'),
('b','الإجمالي','92.00')]
render(cafe,'cafe-ar.png'); render(groc,'grocery-ar.png')
