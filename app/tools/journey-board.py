"""入口から中まで、いま と 陽だまり を2段に並べる見本（docs/design/color-concept.md）。
使い方: uvx -q --from pillow --with numpy python -I app/tools/journey-board.py <撮った画面のフォルダ> <出力.jpg>
フォルダに要るもの: nakama-day / mimamoru / heya（いま）と after-nakama / after-mimamoru / after-heya（試し焼き）の png。
after-* は GameGround の昼の紙を「生成り→砂 0.84」にし、AppMark を Reptiles Cafe にしたビルドで撮る（コードは戻す）。"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R='/Users/uni/projects/reptiles-cafe/'
FB=R+'app/Resources/Fonts/MPLUSRounded1c-Black.ttf'; FM=R+'app/Resources/Fonts/MPLUSRounded1c-ExtraBold.ttf'
shots, out = sys.argv[1], sys.argv[2]
PAPER=(0xFF,0xF8,0xEA); HOME=(0xF4,0xDD,0xC0); INK=(0x2B,0x1A,0x12); SUB=(0x8A,0x6A,0x52)

def icon(top=None, bot=None):
    a=np.asarray(Image.open(R+'app/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png').convert('RGB')).astype(float)
    if top is None: return Image.fromarray(a.astype('uint8'))
    H=a.shape[0]; t=np.linspace(0,1,H)[:,None,None]
    exp=np.array([205,231,254])*(1-t)+np.array([248,198,211])*t          # いまの空色→桃色
    m=np.clip(1-(np.sqrt(((a-exp)**2).sum(-1))-16)/14,0,1)
    m=np.asarray(Image.fromarray((m*255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.2))).astype(float)[...,None]/255
    new=np.array(top)*(1-t)+np.array(bot)*t
    return Image.fromarray((a*(1-m)+np.broadcast_to(new,a.shape)*m).astype('uint8'))

def rounded(im, r):
    m=Image.new('L',im.size,0); ImageDraw.Draw(m).rounded_rectangle((0,0,*im.size),radius=r,fill=255)
    o=Image.new('RGBA',im.size,(0,0,0,0)); o.paste(im.convert('RGB'),(0,0),m); return o

board=Image.open(R+'art/grok/pack11/color-board.jpg').convert('RGB')
op_now=board.crop((20,316,380,1005)); op_new=board.crop((400,316,760,1005))
ph=lambda n: Image.open(f'{shots}/{n}.png')

CW,CH,GAP,LW,TOP=300,652,28,12,150
cols=['アイコン','開店の幕（2秒）','なかま','みまもる','へや']
W=LW+len(cols)*(CW+GAP)+GAP; Hh=TOP+2*(CH+150)+150
B=Image.new('RGB',(W,Hh),PAPER); d=ImageDraw.Draw(B)
d.text((40,34),'入口から中まで：いま と 陽だまり',font=ImageFont.truetype(FB,46),fill=INK)
d.text((42,96),'開く順に左から右へ。同じ1日の中で、色の決まりが途中で変わらないか',font=ImageFont.truetype(FM,24),fill=SUB)
for i,c in enumerate(cols):
    d.text((LW+GAP+i*(CW+GAP),TOP),c,font=ImageFont.truetype(FB,26),fill=INK)

def put(im, x, y, r=34):
    im=im.copy(); im.thumbnail((CW,CH)); im=rounded(im, r)
    sh=Image.new('RGBA',(im.width+40,im.height+40),(0,0,0,0))
    ImageDraw.Draw(sh).rounded_rectangle((20,24,20+im.width,24+im.height),radius=r,fill=(*INK,60))
    sh=sh.filter(ImageFilter.GaussianBlur(9)); B.paste(sh,(x+(CW-im.width)//2-20,y-20),sh)
    B.paste(im,(x+(CW-im.width)//2,y),im); return im.height

rows=[('いま','空色→桃色の入口から、木のカフェへ。\nみまもる・へやは灰色ににごる',
       [icon(), op_now, ph('nakama-day'), ph('mimamoru'), ph('heya')], [None]*5),
      ('陽だまり','入口から中まで、灯に照らされた木の\nカフェ1つ。冷たい色は窓の外だけ',
       [icon((0xFF,0xE3,0x9A),(0xEE,0xAE,0x62)), op_new, ph('after-nakama'), ph('after-mimamoru'), ph('after-heya')],
       ['地を灯寄りの蜂蜜に。生成りだと\nクレスの白い体が地に溶ける','地を生成り→砂に。名前は\n輪に下げた胡桃の看板','名前を Reptiles Cafe に。\n昼の窓の空はそのまま','ぼかした店に、生成り→砂を\n0.84。映像の見本の薄紫が残る','同じ。表の帯と緑は葉の色の\nまま'])]
y=TOP+46
for name,desc,ims,notes in rows:
    fb=ImageFont.truetype(FB,32); d.text((40,y),name,font=fb,fill=INK)
    d.text((40+fb.getlength(name)+20,y+8),desc.replace('\n',''),font=ImageFont.truetype(FM,22),fill=SUB)
    y+=60
    for i,im in enumerate(ims):
        x=LW+GAP+i*(CW+GAP)
        if i==0:   # アイコンは角丸の四角で、画面の高さの上に置く
            ic=im.resize((CW-40,CW-40)); ic=rounded(ic,(CW-40)//4.4)
            B.paste(ic,(x+20,y+40),ic)
        else: put(im,x,y)
        if notes[i]: d.multiline_text((x,y+CH+14),notes[i],font=ImageFont.truetype(FM,19),fill=INK,spacing=6)
    y+=CH+40
B.save(out,quality=88); print(B.size)
