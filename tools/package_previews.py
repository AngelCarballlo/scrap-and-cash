"""Publish real Godot viewport screenshots and original crusher cover. Requires Pillow."""
from pathlib import Path
import sys
from PIL import Image,ImageChops,ImageEnhance,ImageOps,ImageFilter

source=Path(sys.argv[1])
cover_art=Path(sys.argv[2]) if len(sys.argv)>2 else None
project=Path(__file__).resolve().parents[1]
out=project/'docs'/'preview'
out.mkdir(parents=True,exist_ok=True)
for path in ('01-patio','02-prensa','03-mejoras','04-noche','05-pedido'):
    im=Image.open(source/(path+'.png')).convert('RGB')
    assert im.size==(390,844),im.size
    im.save(out/(path+'.jpg'),quality=92,optimize=True,subsampling=0)
frames=[Image.open(p).convert('RGB') for p in sorted((source/'motion').glob('*.png'))]
assert len(frames)>=14
assert ImageChops.difference(frames[0],frames[-1]).getbbox()
contact=Image.new('RGB',(780,1688))
for n,j in enumerate((0,len(frames)//3,len(frames)*2//3,len(frames)-1)):
    contact.paste(frames[j],((n%2)*390,(n//2)*844))
pal=contact.quantize(colors=175)
p=[f.quantize(palette=pal,dither=Image.Dither.NONE) for f in frames]
p[0].save(out/'crusher.gif',save_all=True,append_images=p[1:],duration=[650]+[100]*(len(p)-2)+[900],optimize=True,loop=0,disposal=1)
assert Image.open(out/'crusher.gif').n_frames>10
if cover_art:
    art=Image.open(cover_art).convert('RGB')
    cover=ImageOps.fit(art,(1024,1024),Image.Resampling.LANCZOS,centering=(.54,.48))
    cover=ImageEnhance.Contrast(cover.filter(ImageFilter.GaussianBlur(radius=1.1))).enhance(1.055).quantize(colors=152,dither=Image.Dither.NONE).convert('RGB')
    cover.save(out/'cover.png',optimize=True)
