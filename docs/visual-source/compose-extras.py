"""Compose the 3D renders into portrait interface concepts and the opaque cover."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageFilter
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'preview'; R=Path(__file__).resolve().parent/'rendered'
F=Path('/usr/share/fonts/truetype/artifacts/space-grotesk')
S=3
C={'bg':'#132c44','stripe':'#17334d','deep':'#0d2032','line':'#34546b','text':'#fff3d3','dim':'#bbe3e1','main':'#ffb849','accent':'#fee573','ink':'#233343'}
def window():
 global im,d
 im=Image.new('RGB',(390*S,844*S),C['bg']);d=ImageDraw.Draw(im)
def text(t,x,y,size,fill='text',f='b',anchor='lt'):
 d.text((round(x*S),round(y*S)),t,fill=C.get(fill,fill),font=ImageFont.truetype(str(F/('SpaceGrotesk_700Bold.ttf' if f=='b' else 'SpaceGrotesk_400Regular.ttf')),size*S),anchor=anchor)
def box(x,y,w,h,fill,rad=0,outline=None,sw=1):
 a=tuple(round(i*S) for i in (x,y,x+w,y+h)); fill=C.get(fill,fill)
 if outline:outline=C.get(outline,outline)
 if rad:d.rounded_rectangle(a,rad*S,fill=fill,outline=outline,width=sw*S)
 else:d.rectangle(a,fill=fill,outline=outline,width=sw*S)
def line(pts,fill,width=1):d.line([(round(x*S),round(y*S)) for x,y in pts],fill=C.get(fill,fill),width=width*S,joint='curve')
def image(filename,x,y,ww,hh,with_shadow=False):
 g=Image.open(R/(filename+'.png')).convert('RGBA')
 bounds=g.getbbox()
 if not bounds: raise ValueError(filename)
 g=g.crop(bounds); k=min(ww*S/g.width,hh*S/g.height)
 g=g.resize((round(g.width*k),round(g.height*k)),Image.Resampling.LANCZOS)
 x=round((x+ww/2)*S-g.width/2);y=round((y+hh/2)*S-g.height/2)
 if with_shadow:
    alpha=g.getchannel('A').point(lambda i:i*.38).filter(ImageFilter.GaussianBlur(radius=6*S))
    shadow=Image.new('RGB',g.size,C['deep']);im.paste(shadow,(x,y+8*S),alpha)
 im.paste(g,(x,y),g)
def button(y,label,main=True):
 if main:box(20,y+4,350,55,'#a86431',12)
 box(20,y,350,55,'main' if main else 'stripe',12,None if main else 'line')
 text(label,195,y+17,19,'ink' if main else 'text','b','mt')
def back(y=58):
 box(20,y,43,43,'stripe',10,'line')
 line([(43,y+13),(35,y+21),(43,y+29)],'text',2)
def out(name):
 im.save(OUT/name,optimize=True,quality=87,subsampling=0)
def home():
 window()
 text('Scrap',18,115,82,'text')
 text('& Cash',18,193,82,'main')
 text('Coloca piezas. Cobra la cadena.',21,279,17,'dim','r')
 image('home-prop',18,321,353,288,True)
 button(655,'Jugar')
 button(723,'Guía de piezas',False)
 text('Récord: 2.840',195,802,14,'dim','r','mt')
 out('01-taller.jpg')
def guide():
 window();back()
 text('Piezas',80,67,26)
 box(20,124,350,331,'stripe',15,'line')
 image('battery',43,146,304,193,True)
 text('Batería',40,353,29)
 text('Activa las piezas que la toquen',43,396,16,'dim','r')
 text('por arriba, abajo o a los lados.',43,420,16,'dim','r')
 text('Efecto en cadena',21,480,19)
 for i,(name,es) in enumerate([('battery','Batería'),('fan','Ventilador'),('radio','Radio')]):
    x=20+120*i
    box(x,517,109,114,'deep',10,'main' if i==0 else 'line')
    image(name,x+11,529,87,63)
    text(es,x+54.5,604,13,'text','b','mt')
 text('Toca una pieza para ver cómo funciona.',195,666,14,'dim','r','mt')
 button(747,'Volver al taller',False)
 out('03-piezas.jpg')
def result():
 window();back()
 text('Fin de la partida',80,70,23)
 text('3.160',195,123,73,'text','b','mt')
 box(119,203,152,34,'main',8)
 text('Nuevo récord',195,211,15,'ink','b','mt')
 image('full-bench',75,258,240,219,True)
 text('Sin huecos ni cargas',195,493,17,'dim','r','mt')
 box(20,540,350,108,'stripe',12,'line')
 for i,(s,n) in enumerate([('Piezas cobradas','2.470'),('Bonos de cadena','+690')]):
    yy=559+43*i
    text(s,37,yy,17,'text','r')
    text(n,351,yy,17,'accent' if i else 'text','b','rt')
 line([(36,590),(353,590)],'line',1)
 button(691,'Otra partida')
 text('Volver al taller',195,778,15,'dim','b','mt')
 out('04-resultado.jpg')
def cover():
 g=Image.open(R/'icon-prop.png').convert('RGBA')
 i=Image.new('RGB',(1024,1024),C['bg'])
 x1,y1,x2,y2=g.getbbox();assert x1>20 and x2<1004,(x1,y1,x2,y2)
 g=g.crop((x1,y1,x2,y2))
 g.thumbnail((868,868),Image.Resampling.LANCZOS)
 x=(1024-g.width)//2;y=(1024-g.height)//2
 alpha=g.getchannel('A').filter(ImageFilter.GaussianBlur(radius=14)).point(lambda n:n*.61)
 i.paste(Image.new('RGB',g.size,'#0a1d30'),(x,y+23),alpha);i.paste(g,(x,y),g)
 i.filter(ImageFilter.GaussianBlur(radius=.9)).quantize(144,dither=Image.Dither.NONE).convert('RGB').save(OUT/'cover.png',optimize=True)
if __name__=='__main__':home();guide();result();cover()
