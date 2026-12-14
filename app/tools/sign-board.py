"""Grok の看板（字なしの板・マゼンタ地）を切り抜き、字を入れて、開店の幕の1コマにはめて見せる（grok-pack-11.md S1）。
使い方: uvx -q --from pillow --with numpy python -I app/tools/sign-board.py <看板.png> <1コマ.png> <出力フォルダ>
出るもの: sign.png（字入りの看板・透明地）と sign-preview.jpg（はめた見本）"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R='/Users/uni/projects/reptiles-cafe/'
FB=R+'app/Resources/Fonts/MPLUSRounded1c-Black.ttf'
src, framep, outd = sys.argv[1:4]
INK=(0x2B,0x1A,0x12); PAPER=(0xFF,0xF8,0xEA); HOME=(0xF4,0xDD,0xC0)
G_TOP=np.array([0xFF,0xE2,0x8A]); G_BOT=np.array([0xF0,0xA8,0x30])

# 1) 切り抜き：四隅から地の色を取り、距離で透明度を決め、縁の混ざりを地の色ぶん戻す
a=np.asarray(Image.open(src).convert('RGB')).astype(float); H,W,_=a.shape
bg=np.median(np.concatenate([a[:8,:8],a[:8,-8:],a[-8:,:8],a[-8:,-8:]]).reshape(-1,3),0)
d=np.sqrt(((a-bg)**2).sum(-1)); al=np.clip((d-28)/40,0,1)
rgb=np.clip((a-(1-al[...,None])*bg)/np.maximum(al[...,None],1e-3),0,255)
img=np.dstack([rgb,al*255]).astype('uint8')

# 2) 板を横長に：木目は横に流れるので、板の中ほどの帯を抜いてつなぐ
rows=np.where((al>0.5).sum(1)>W*0.6)[0]; top,bot=int(rows.min()),int(rows.max())   # 板の上下
cut0=top+int((bot-top)*0.36); cut1=top+int((bot-top)*0.70)
img=np.concatenate([img[:cut0],img[cut1:]]); sign=Image.fromarray(img,'RGBA')
sign=sign.crop(sign.getbbox()); bot-= (cut1-cut0)
cols=np.where((np.asarray(sign)[...,3]>128)[bot-10])[0]; bl,br=int(cols.min()),int(cols.max())   # 板の左右

# 3) 字：金を板に。字は動かさず、のちに1字ずつ灯る（opening-title.py）。ここは灯った後の姿
S=sign.copy(); bw=br-bl; mid_top=top+ (bot-top)*0.08
f=ImageFont.truetype(FB,int(bw*0.15)); s=ImageFont.truetype(FB,int(bw*0.05))
word='Reptiles'; tw=f.getlength(word); asc,desc=f.getmetrics()
cafe='C A F E'; cw=s.getlength(cafe); sasc,_=s.getmetrics()
block=asc+desc*0.35+sasc; y0=top+(bot-top-block)/2-bw*0.006; x0=bl+(bw-tw)/2
L=Image.new('L',S.size,0); ImageDraw.Draw(L).text((x0,y0),word,font=f,fill=255)
yc=y0+asc+desc*0.35; ImageDraw.Draw(L).text((bl+(bw-cw)/2,yc),cafe,font=s,fill=255)
ym=yc+sasc*0.55
for sg in (-1,1):
    inner=bl+bw/2+sg*(cw/2+bw*0.02); xa,xb=sorted((inner,inner+sg*bw*0.09))
    ImageDraw.Draw(L).rounded_rectangle((xa,ym-bw*0.0035,xb,ym+bw*0.0035),radius=3,fill=255)
grad=np.linspace(0,1,S.height)[:,None]; ys,ye=y0+asc*0.15,yc+sasc
t=np.clip((np.arange(S.height)[:,None]-ys)/(ye-ys),0,1)
gold=(G_TOP*(1-t)[...,None]+G_BOT*t[...,None]).repeat(S.width,1).reshape(S.height,S.width,3)
lm=np.asarray(L).astype(float)/255
# 彫りの影（下へ少し）と、灯の照り返し（字の周りにごく薄く）
sh=np.asarray(L.filter(ImageFilter.GaussianBlur(bw*0.003)).transform(L.size,Image.AFFINE,(1,0,0,0,1,-bw*0.004))).astype(float)/255
glow=np.asarray(L.filter(ImageFilter.GaussianBlur(bw*0.018))).astype(float)/255
base=np.asarray(S).astype(float); A=base[...,3:]/255
c=base[...,:3]
c=c*(1-0.55*sh[...,None])+np.array(INK)*0.55*sh[...,None]
c=c+(np.array([255,190,80])-c)*(0.22*glow[...,None])
c=c*(1-lm[...,None])+gold*lm[...,None]
S=Image.fromarray(np.dstack([c,base[...,3]]).clip(0,255).astype('uint8'),'RGBA')
S.save(f'{outd}/sign.png')

# 4) 1コマにはめる：地を陽だまりに。scene<1 なら輪の絵を縮めて上へ寄せ、空いた下に大きい看板を下げる（地が無地なので継ぎ目は出ない）
fr=Image.open(framep).convert('RGB'); FW,FH=fr.size; fa=np.asarray(fr).astype(float)
tt=np.linspace(0,1,FH)[:,None,None]
exp=np.array([202,230,252])*(1-tt)+np.array([243,197,210])*tt
grad=np.array(PAPER)*(1-tt)+np.array(HOME)*tt
m=np.clip(1-(np.sqrt(((fa-exp)**2).sum(-1))-14)/14,0,1)[...,None]
scene=Image.fromarray(np.dstack([fa,(1-m[...,0])*255]).astype('uint8'),'RGBA')   # 地を抜いた輪の絵
def place(name, sc, top, signw):
    out=Image.fromarray(np.broadcast_to(grad,(FH,FW,3)).astype('uint8')).convert('RGBA')
    sn=scene.resize((int(FW*sc),int(FH*sc)),Image.LANCZOS); out.alpha_composite(sn,((FW-sn.width)//2,int(FH*top)))
    al=np.asarray(sn)[...,3]; ringc=np.asarray(sn)[...,:3].astype(int)
    k=FW*signw/bw; sg_=S.resize((int(S.width*k),int(S.height*k)),Image.LANCZOS); x=(FW-sg_.width)//2
    # 鎖の上端を、鎖の位置の金の輪の下端にかける
    g=(ringc[...,0]>215)&(ringc[...,1]>140)&(ringc[...,2]<100)&(al>200)
    cx=int(sg_.width*0.147)+x-(FW-sn.width)//2; ys=np.where(g[:,max(0,min(sn.width-1,cx))])[0]
    y=int(FH*top)+int(ys.max())-int(sg_.height*0.03)
    shd=Image.merge('RGBA',(*Image.new('RGB',sg_.size,INK).split(),sg_.split()[3].point(lambda p:int(p*0.3)))).filter(ImageFilter.GaussianBlur(8))
    out.alpha_composite(shd,(x,y+8)); out.alpha_composite(sg_,(x,y))
    out.convert('RGB').save(f'{outd}/{name}.png'); print(name,'sign',x,y,sg_.size,'bottom',(y+sg_.height)/FH)
place('sign-frame-a',1.0,0.0,0.70)
place('sign-frame-b',0.86,0.045,0.80)
place('sign-frame-c',1.0,-0.06,0.80)
