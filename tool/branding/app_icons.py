#!/usr/bin/env python3
"""Generate every app/launcher icon and the web favicon from one source image.

Run from the repository root:

    python3 tool/branding/app_icons.py [tool/branding/app_icon_source.jpg]

The source is the square eBoleia Motorista icon (rounded orange frame on a white
background). Outputs:

- Android: legacy `ic_launcher.png` (rounded, transparent corners) and the adaptive
  `ic_launcher_foreground.png` (icon inside the 66 % safe zone, on the orange
  `ic_launcher_background` colour).
- iOS / macOS: every size listed in the AppIcon `Contents.json` (opaque: the corners
  outside the frame are filled with the frame's orange, the system rounds them).
- Web: favicon, PWA icons (any + maskable) and the apple-touch-icon.
- Windows: `app_icon.ico`.

Requires: Pillow.
"""
import json
import os
import sys

from PIL import Image, ImageDraw

SRC = sys.argv[1] if len(sys.argv) > 1 else 'tool/branding/app_icon_source.jpg'
ORANGE = (0xFF, 0x79, 0x00)        # ic_launcher_background / brand orange
FRAME_ORANGE = (0xF8, 0x62, 0x00)  # outer edge of the icon's frame
CORNER_RADIUS = 0.285              # frame corner radius, as a fraction of the side
ADAPTIVE_SCALE = 0.62              # icon side on the 108 dp adaptive canvas
MASKABLE_SCALE = 0.70              # icon side in the PWA maskable safe area (80 % circle)


def load():
    im = Image.open(SRC).convert('RGB')
    side = min(im.size)
    left, top = (im.width - side) // 2, (im.height - side) // 2
    return im.crop((left, top, left + side, top + side)).resize((1024, 1024), Image.LANCZOS)


def rounded_mask(size, radius_frac, inset=2):
    big = size * 4
    mask = Image.new('L', (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (inset * 4, inset * 4, big - 1 - inset * 4, big - 1 - inset * 4), radius=int(big * radius_frac), fill=255)
    return mask.resize((size, size), Image.LANCZOS)


def rounded(src):
    out = src.convert('RGBA')
    out.putalpha(rounded_mask(src.width, CORNER_RADIUS))
    return out


def opaque(src, fill=FRAME_ORANGE):
    base = Image.new('RGBA', src.size, fill + (255,))
    base.alpha_composite(rounded(src))
    return base.convert('RGB')


def on_canvas(icon_rgba, scale, background):
    size = icon_rgba.width
    canvas = Image.new('RGBA', (size, size), background)
    inner = int(size * scale)
    small = icon_rgba.resize((inner, inner), Image.LANCZOS)
    canvas.alpha_composite(small, ((size - inner) // 2, (size - inner) // 2))
    return canvas


def save(img, path, size):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path, optimize=True)
    print(f'{path} ({size}px)')


def appiconset(folder, img):
    contents = json.load(open(os.path.join(folder, 'Contents.json')))
    for entry in contents['images']:
        name = entry.get('filename')
        if not name:
            continue
        points = float(entry['size'].split('x')[0])
        scale = int(entry.get('scale', '1x').rstrip('x'))
        save(img, os.path.join(folder, name), int(round(points * scale)))


def main():
    src = load()
    round_icon = rounded(src)
    opaque_icon = opaque(src)

    # Android
    res = 'android/app/src/main/res'
    for density, legacy, adaptive in [('mdpi', 48, 108), ('hdpi', 72, 162), ('xhdpi', 96, 216),
                                      ('xxhdpi', 144, 324), ('xxxhdpi', 192, 432)]:
        save(round_icon, f'{res}/mipmap-{density}/ic_launcher.png', legacy)
        save(on_canvas(round_icon, ADAPTIVE_SCALE, (0, 0, 0, 0)), f'{res}/mipmap-{density}/ic_launcher_foreground.png', adaptive)

    # iOS / macOS
    appiconset('ios/Runner/Assets.xcassets/AppIcon.appiconset', opaque_icon)
    appiconset('macos/Runner/Assets.xcassets/AppIcon.appiconset', round_icon)

    # Web
    save(round_icon, 'web/favicon.png', 48)
    save(round_icon, 'web/icons/Icon-192.png', 192)
    save(round_icon, 'web/icons/Icon-512.png', 512)
    maskable = on_canvas(round_icon, MASKABLE_SCALE, ORANGE + (255,)).convert('RGB')
    save(maskable, 'web/icons/Icon-maskable-192.png', 192)
    save(maskable, 'web/icons/Icon-maskable-512.png', 512)
    save(opaque_icon, 'web/icons/apple-touch-icon.png', 180)

    # Windows
    round_icon.save('windows/runner/resources/app_icon.ico', sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print('windows/runner/resources/app_icon.ico')


if __name__ == '__main__':
    main()
