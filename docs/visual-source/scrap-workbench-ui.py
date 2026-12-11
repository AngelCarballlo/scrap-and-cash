"""Composite the original rendered game state and functional mock HUD."""
from pathlib import Path
import math
from PIL import Image,ImageDraw,ImageFont
DIR=Path(__file__).resolve().parent
S=3
C={'bg':'#132c44','stripe':'#17334d','deep':'#0d2032','line':'#34546b','text':'#fff3d3','dim':'#bbe3e1','main':'#ffb849','accent':'#fee573','ink':'#233343'}
im=Image.new('RGB',(390*S,844*S),C['bg'])
d=ImageDraw.Draw(im)
fontloc=Path('/usr/share/fonts/truetype/artifacts/space-grotesk')
fonts={k:fontloc/f'SpaceGrotesk_{n}.ttf' for k,n in [('r','400Regular'),('b','700Bold')]}
def text(t,x,y,size,fill='text',f='b',anchor='lt'):
    d.text((round(x*S),round(y*S)),t,fill=C.get(fill,fill),font=ImageFont.truetype(str(fonts[f]),size*S),anchor=anchor)
def box(x,y,w,h,fill,rad=0,outline=None,sw=1):
    b=tuple(round(i*S) for i in (x,y,x+w,y+h)); fill=C.get(fill,fill)
    if outline:outline=C.get(outline,outline)
    if rad:d.rounded_rectangle(b,rad*S,fill=fill,outline=outline,width=sw*S)
    else:d.rectangle(b,fill=fill,outline=outline,width=sw*S)
def line(pts,fill,width=1):
    d.line([(round(x*S),round(y*S)) for x,y in pts],fill=C.get(fill,fill),width=width*S,joint='curve')
def poly(pts,c):
    d.polygon([(round(x*S),round(y*S)) for x,y in pts],fill=C.get(c,c))
def charge(x,y,n,active):
    shape=[(.56,.04),(.09,.56),(.43,.56),(.31,.97),(.91,.34),(.57,.34),(.69,.04)]
    poly([(x+u*n,y+v*n) for u,v in shape],'accent' if active else 'line')

# Sketch nothing outside the playable interface: portrait safe areas, HUD, tray and action.

text('Turno 9',19,67,16,'dim','b')
box(329,51,43,43,'stripe',10,'line')
box(344,63,4,18,'text',1);box(353,63,4,18,'text',1)
box(19,103,351,78,'stripe',10,'line')
line([(198,115),(198,169)],'line',1)
text('Puntos',33,117,13,'dim','r')
text('1.460',32,135,32,'text')
text('Récord',217,117,13,'dim','r')
text('2.840',216,135,32,'text')

box(19,197,351,71,'deep',10)
# Simple small native cue, playing piece itself is in the real rendered bench below.
box(31,208,46,46,'stripe',9)
box(38,227,32,8,'#693842',1)
box(41,222,25,14,'#f8a9ca',6)
box(38,222,7,14,'#df824d',2);box(63,222,7,14,'#df824d',2)
line([(47,225),(60,225)],'#ffebda',1)
text('Siguiente',88,213,13,'dim','r')
text('Fusible',87,234,19)
text('Cargas',340,215,13,'dim','r','rt')
for i in range(3):charge(274+23*i,233,17,i<2)

g=Image.open(DIR/'scrap-geometry.png').convert('RGBA')
bounds=g.getbbox()
if not bounds: raise ValueError('transparent geometry')
g=g.crop(bounds)
scale=min(355*S/g.width,365*S/g.height)
g=g.resize((round(g.width*scale),round(g.height*scale)),Image.Resampling.LANCZOS)
oy=274+(370-g.height/S)/2
ox=(390*S-g.width)//2
im.paste(g,(ox,round(oy*S)),g)
text('Batería, ventilador y radio',195,660,19,'text','b','mt')
text('3 piezas marcadas · usa 1 carga',195,688,13,'dim','r','mt')
box(19,722,351,59,'#a86431',12)
box(19,718,351,59,'main',12)
text('Romper cadena',36,739,20,'ink')
box(281,730,75,35,'accent',8)
text('+180',318.5,738,18,'ink','b','mt')
text('Toca otra pieza para cambiar la selección',195,795,12,'dim','r','mt')
im.save(DIR/'scrap-and-cash.png',optimize=True)
