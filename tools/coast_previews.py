"""Package Godot capture, actual routed play, and in-engine icon."""
from pathlib import Path
import sys
from PIL import Image, ImageChops

source = Path(sys.argv[1])
dest = Path(__file__).resolve().parents[1] / 'docs' / 'preview'
for name in ['01-entrada','02-hallazgo','03-carta','04-grua','05-activa','06-relevo']:
    im = Image.open(source / f'{name}.png').convert('RGB')
    assert im.size == (390, 844)
    im.save(dest / f'{name}.jpg', quality=89, optimize=True, subsampling=0)
frames = [Image.open(p).convert('RGB') for p in sorted((source / 'walk').glob('*.png'))]
assert len(frames) >= 12 and ImageChops.difference(frames[0], frames[-1]).getbbox()
frames = [f.resize((240, 520), Image.Resampling.LANCZOS) for f in [*frames[:-1:2], frames[-1]]]
palette = frames[len(frames)//2].quantize(colors=96)
frames = [f.quantize(palette=palette, dither=Image.Dither.NONE) for f in frames]
frames[0].save(dest / 'darsena.gif', save_all=True, append_images=frames[1:],
               duration=[550]+[310]*(len(frames)-2)+[900], optimize=True, loop=0)
icon = Image.open(sys.argv[2]).convert('RGB')
assert icon.size == (1024,1024)
icon.quantize(colors=208, dither=Image.Dither.NONE).convert("RGB").save(dest / 'cover.png', optimize=True)
