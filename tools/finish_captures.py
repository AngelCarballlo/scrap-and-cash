"""Publish real Godot viewport captures into README asset paths. Requires Pillow."""
from pathlib import Path
import sys
from PIL import Image, ImageChops

s=Path(sys.argv[1])
project=Path(__file__).resolve().parents[1]
out=project/'docs'/'preview'
out.mkdir(parents=True,exist_ok=True)
for path in ('01-taller','02-partida','03-encargos','04-resultado'):
    rgba=Image.open(s/(path+'.png')).convert('RGB')
    assert rgba.size==(390,844),rgba.size
    rgba.save(out/(path+'.jpg'),quality=92,optimize=True,subsampling=0)
frames=[Image.open(p).convert('RGB') for p in sorted((s/'motion').glob('*.png'))]
assert len(frames)==23
assert ImageChops.difference(frames[0],frames[-1]).getbbox()
# Use a single shared palette to keep colors stable while the chain is moving.
contact=Image.new('RGB',(390*2,844*2))
for n,j in enumerate((0,5,11,22)):
    contact.paste(frames[j],((n%2)*390,(n//2)*844))
pal=contact.quantize(colors=160)
p=[f.quantize(palette=pal,dither=Image.Dither.NONE) for f in frames]
p[0].save(out/'chain.gif',save_all=True,append_images=p[1:],duration=[650]+[45]*21+[710],optimize=True,loop=0,disposal=1)
assert Image.open(out/'chain.gif').n_frames>10
cover=Image.open(s/'icon-runtime-source.png').convert('RGB')
if cover.size==(390,844):
    cover=cover.crop((0,226,390,616)).resize((1024,1024),Image.Resampling.LANCZOS)
assert cover.size==(1024,1024)
cover.save(out/'cover.png',optimize=True)
