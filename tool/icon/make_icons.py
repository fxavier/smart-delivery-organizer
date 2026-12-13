"""Renders van.svg into the Android and iOS launcher icons.

Needs rsvg-convert and Pillow. Run from the repo root:
    python3 tool/icon/make_icons.py
"""
import io, json, subprocess
from pathlib import Path
from PIL import Image

BRAND = (0xF4, 0x5C, 0x23)
SVG = Path(__file__).with_name('van.svg')
RES = Path('android/app/src/main/res')
IOS = Path('ios/Runner/Assets.xcassets/AppIcon.appiconset')


def van(px: int) -> Image.Image:
    png = subprocess.run(['rsvg-convert', '-w', str(px), '-h', str(px), str(SVG)],
                         check=True, capture_output=True).stdout
    return Image.open(io.BytesIO(png)).convert('RGBA')


def full(px: int) -> Image.Image:
    """Van on the brand colour, opaque (iOS rejects alpha). Zoomed past the
    adaptive safe zone, since iOS and legacy Android do not shrink icons."""
    big = round(px * 1.25)
    m = (big - px) // 2
    bg = Image.new('RGBA', (px, px), BRAND + (255,))
    return Image.alpha_composite(bg, van(big).crop((m, m, m + px, m + px))).convert('RGB')


# Android: legacy square icon (API < 26) + adaptive foreground (108dp layer).
for dpi, scale in {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}.items():
    d = RES / f'mipmap-{dpi}'
    full(round(48 * scale)).save(d / 'ic_launcher.png')
    van(round(108 * scale)).save(d / 'ic_launcher_foreground.png')

# iOS: every size listed in Contents.json.
for img in json.loads((IOS / 'Contents.json').read_text())['images']:
    px = round(float(img['size'].split('x')[0]) * int(img['scale'][0]))
    full(px).save(IOS / img['filename'])
