from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
FB='/Users/uni/projects/reptiles-cafe/app/Resources/Fonts/MPLUSRounded1c-Black.ttf'
FM='/Users/uni/projects/reptiles-cafe/app/Resources/Fonts/MPLUSRounded1c-ExtraBold.ttf'
def F(p,s): return ImageFont.truetype(p,s)
WALNUT=(0x3A,0x24,0x18); INK=(0x2B,0x1A,0x12); PAPER=(0xFF,0xF8,0xEA); HOME=(0xF4,0xDD,0xC0)
LAMP=(0xFF,0xC2,0x33); WOOD=(0xC9,0x84,0x4A); LEAF=(0x5D,0xBB,0x3F); BRASS=(0xA9,0x7C,0x3C); CREAM=(0xFF,0xF3,0xD6)

def rekey(im, top, bot):
    a=np.asarray(im.convert('RGB')).astype(float); H,W,_=a.shape
    t=np.linspace(0,1,H)[:,None,None]
    exp=np.array([202,230,252])*(1-t)+np.array([243,197,210])*t
    new=np.array(top)*(1-t)+np.array(bot)*t
    d=np.sqrt(((a-exp)**2).sum(-1))
    m=np.clip(1-(d-14)/14,0,1)[...,None]
    out=a*(1-m)+np.broadcast_to(new,(H,W,3))*m
    return Image.fromarray(out.astype('uint8'))

def soft_shadow(layer, k=1, a=0.28):
    al=layer.split()[3].point(lambda p:int(p*a))
    sh=Image.merge('RGBA',(*Image.new('RGB',layer.size,INK).split(),al)).filter(ImageFilter.GaussianBlur(6*k))
    o=Image.new('RGBA',layer.size,(0,0,0,0)); o.alpha_composite(sh,(0,int(5*k))); o.alpha_composite(layer); return o

def wordmark(W, ink=INK, edge=6, size=104):
    f=F(FB,size); s=F(FB,int(size*0.33))
    L=Image.new('RGBA',(W,int(size*1.9)),(0,0,0,0)); d=ImageDraw.Draw(L)
    tw=f.getlength('Reptiles'); x=(W-tw)/2
    d.text((x,0),'Reptiles',font=f,fill=WALNUT,stroke_width=edge+2,stroke_fill=WALNUT)
    d.text((x,0),'Reptiles',font=f,fill=(255,255,255),stroke_width=edge,stroke_fill=(255,255,255))
    d.text((x,0),'Reptiles',font=f,fill=ink)
    asc,desc=f.getmetrics(); y=asc+int(desc*0.55)
    c='C A F E'; cw=s.getlength(c); cx=(W-cw)/2
    d.text((cx,y),c,font=s,fill=(255,255,255),stroke_width=4,stroke_fill=(255,255,255)); d.text((cx,y),c,font=s,fill=ink)
    ym=y+s.getmetrics()[0]*0.55
    for sg in (-1,1):
        inner=W/2+sg*(cw/2+16); xa,xb=sorted((inner,inner+sg*80))
        d.rounded_rectangle((xa-2,ym-5,xb+2,ym+5),radius=5,fill=(255,255,255)); d.rounded_rectangle((xa,ym-3,xb,ym+3),radius=3,fill=LAMP)
    return L.crop(L.getbbox())

def plaque(W):
    f=F(FB,84); s=F(FB,28)
    tw=f.getlength('Reptiles'); pw=int(tw+140); ph=190
    L=Image.new('RGBA',(pw+20,ph+20),(0,0,0,0)); d=ImageDraw.Draw(L)
    d.rounded_rectangle((10,14,pw+10,ph+14),radius=34,fill=(0x1E,0x12,0x0B))          # 厚み
    d.rounded_rectangle((10,10,pw+10,ph+8),radius=34,fill=WALNUT)
    d.rounded_rectangle((20,20,pw,ph-2),radius=26,outline=BRASS,width=3)
    d.text(((pw+20-tw)/2,32),'Reptiles',font=f,fill=CREAM)
    c='C A F E'; cw=s.getlength(c); y=32+f.getmetrics()[0]+6
    d.text(((pw+20-cw)/2,y),c,font=s,fill=LAMP)
    for sg in (-1,1):
        inner=(pw+20)/2+sg*(cw/2+14); xa,xb=sorted((inner,inner+sg*54)); ym=y+s.getmetrics()[0]*0.55
        d.rounded_rectangle((xa,ym-2,xb,ym+2),radius=2,fill=BRASS)
    # 吊り金具：金の輪へ
    return L

base=Image.open('full.png').convert('RGB'); W,H=base.size
warm=rekey(base,PAPER,HOME)

def frame(img, kind):
    im=img.convert('RGBA')
    if kind=='bottom':
        wm=soft_shadow(wordmark(W)); im.alpha_composite(wm,((W-wm.width)//2,int(H*0.85)))
    elif kind=='plaque':
        p=soft_shadow(plaque(W),a=0.35); im.alpha_composite(p,((W-p.width)//2,int(H*0.79)))
    elif kind=='top':
        wm=soft_shadow(wordmark(W,size=96)); im.alpha_composite(wm,((W-wm.width)//2,int(H*0.035)))
    return im.convert('RGB')

cells=[('いま','空色→桃色の地／名前は下',frame(base,'bottom')),
       ('案1 陽だまり＋看板','生成り→砂の地／名前は輪に下げた看板',frame(warm,'plaque')),
       ('案2 陽だまり＋上','生成り→砂の地／名前は上の余白',frame(warm,'top'))]
cw,ch=360,690
B=Image.new('RGB',(cw*3+80,ch+340),PAPER); d=ImageDraw.Draw(B)
d.text((20,18),'色の設計：陽だまりのカフェ',font=F(FB,40),fill=INK)
sw=[('生成り',PAPER,'地'),('砂',HOME,'地の下'),('胡桃',WALNUT,'字・選択'),('木',WOOD,'構造'),('灯',LAMP,'光る時だけ'),('葉',LEAF,'生きもの・よい')]
for i,(n,c,r) in enumerate(sw):
    x=20+i*183; d.rounded_rectangle((x,80,x+165,160),radius=14,fill=c,outline=(0xE8,0xD2,0xAE),width=2)
    d.text((x,168),n,font=F(FB,24),fill=INK); d.text((x,200),r,font=F(FM,20),fill=(0x8A,0x6A,0x52))
for i,(t,s,im) in enumerate(cells):
    x=20+i*(cw+20); y=250
    d.text((x,y),t,font=F(FB,26),fill=INK); d.text((x,y+34),s,font=F(FM,17),fill=(0x8A,0x6A,0x52))
    B.paste(im.resize((cw,ch),Image.LANCZOS),(x,y+66))
B.save('color-board.jpg',quality=90); print(B.size)
