#!/usr/bin/env python3
"""Re-skin the legacy raster/SVG assets with the eBoleia Motorista identity.

Run from the repository root:

    python3 tool/branding/rebrand_assets.py <path-to-extracted-Icons-kit>

What it does (idempotent on a clean checkout of the legacy assets):

1. Icons with an equivalent in `eBoleia_Motorista_Icons.zip` are re-rendered
   from the kit SVG *in place* (same file name and pixel size, so every
   `Image.asset(Images.x, color: ...)` call keeps working). The colour is
   chosen from the role of the original icon: brand teal -> orange #FF7900,
   neutral -> black/grey, and semantic colours (red/green/blue/amber) keep
   their meaning with the new palette.
2. Every other PNG/JPG in `assets/image` and every SVG in `assets/svg` gets
   the legacy teal hue moved to the orange brand hue. Other colours are left
   untouched, so semantic colours, flags and photos are preserved.

Requires: Pillow and `rsvg-convert` (librsvg2-bin).
"""
import colorsys
import glob
import os
import re
import subprocess
import sys
import tempfile

from PIL import Image

ORANGE = (0xFF, 0x79, 0x00)
BLACK = (0x11, 0x11, 0x11)
GREY = (0x75, 0x75, 0x75)
WHITE = (0xFF, 0xFF, 0xFF)
RED = (0xE5, 0x39, 0x35)
GREEN = (0x28, 0xA7, 0x45)
BLUE = (0x21, 0x96, 0xF3)
AMBER = (0xFF, 0xB3, 0x00)

ORANGE_HUE = 28.5 / 360.0
TEAL_RANGE = (150 / 360.0, 200 / 360.0)
TEAL_REF_VALUE = 0xA0 / 255.0  # value (HSV) of the legacy brand teal #00A08D

# legacy file (assets/image) -> kit icon (category/name)
ICON_MAP = {
    'acc_number_icon.png': 'payment/card',
    'active_hour_icon.png': 'mobility/clock',
    'alert_icon.png': 'safety/warning',
    'arrow_right.png': 'navigation/forward',
    'availability_icon.png': 'mobility/schedule_trip',
    'backward_icon.png': 'navigation/back',
    'box_lock_icon.png': 'auth/change_password',
    'calender.png': 'mobility/calendar',
    'calender_icon.png': 'mobility/calendar',
    'call.png': 'auth/call',
    'call_new_icon.png': 'auth/call',
    'customer_call.png': 'auth/call',
    'car_front_icon.png': 'mobility/car',
    'chat_image.png': 'communication/message',
    'conversation_icon.png': 'communication/message',
    'customer_message.png': 'communication/message',
    'message_icon.png': 'communication/message',
    'circular_clock_icon.png': 'mobility/clock',
    'clock_icon.png': 'mobility/clock',
    'clip.png': 'communication/attachment',
    'pick_file.png': 'communication/attachment',
    'cloud_upload_icon.png': 'auth/upload',
    'coin.png': 'payment/earnings',
    'copyIcon.png': 'communication/copy',
    'coupon.png': 'payment/coupon',
    'discount_icon.png': 'payment/discount',
    'cross_icon.png': 'navigation/close',
    'current_location_icon.png': 'location/current_location',
    'customer_route_icon.png': 'mobility/route',
    'distance_calculated_icon.png': 'mobility/route',
    'two_point_map_marker.png': 'mobility/route',
    'download_icon.png': 'communication/download',
    'driving_icon.png': 'driver/steering_wheel',
    'edit_icon.png': 'auth/edit',
    'email.png': 'auth/email',
    'error_message_icon.png': 'safety/warning',
    'exit_icon.png': 'navigation/logout',
    'logout_icon.png': 'navigation/logout',
    'fare_price.png': 'mobility/fare',
    'waiting_price.png': 'mobility/waiting',
    'filter_vertical_icon.png': 'navigation/filter',
    'forward_icon.png': 'navigation/forward',
    'gallery_icon.png': 'communication/gallery',
    'pick_image.png': 'communication/gallery',
    'help_and_support.png': 'communication/support',
    'identity.png': 'auth/identity',
    'leaderboard_icon.png': 'payment/level',
    'location.png': 'location/location',
    'lock.png': 'auth/lock',
    'password.png': 'auth/password',
    'menu_icon.png': 'navigation/menu',
    'my_earn_icon.png': 'payment/earnings',
    'payment_icon.png': 'payment/cash',
    'payment_type_icon.png': 'payment/card',
    'notification_business_icon.png': 'communication/file',
    'notification_chatting_icon.png': 'communication/message',
    'notification_coupon_icon.png': 'payment/coupon',
    'notification_fund_icon.png': 'payment/add_fund',
    'notification_level_icon.png': 'payment/level',
    'notification_others_icon.png': 'navigation/notification',
    'notification_parcel_icon.png': 'mobility/parcel',
    'notification_referral_icon.png': 'payment/referral',
    'notification_review_icon.png': 'preferences/review',
    'notification_safety_alert_icon.png': 'safety/shield_check',
    'notification_trip_icon.png': 'mobility/car',
    'notification_wallet_icon.png': 'payment/wallet',
    'notification_approved_icon.png': 'safety/success',
    'notification_rejection_icon.png': 'safety/failed',
    'parcel_delivery_icon.png': 'mobility/parcel',
    'person.png': 'auth/person',
    'user_icon.png': 'auth/person',
    'profile_icon.png': 'navigation/profile',
    'privacy_policy.png': 'safety/privacy',
    'terms-and-conditions.png': 'safety/terms',
    'refer_icon.png': 'payment/referral',
    'review_icon.png': 'preferences/review',
    'ride_share_icon.png': 'mobility/car',
    'right_sign_icon.png': 'navigation/check',
    'selected_icon.png': 'navigation/check',
    'send_message.png': 'communication/send_message',
    'setting_icon.png': 'navigation/settings',
    'share_right.png': 'communication/share',
    'share_location.png': 'location/share_location',
    'shield_check_icon.png': 'safety/shield_check',
    'success_message_icon.png': 'safety/success',
    'target_location_icon.png': 'location/target_location',
    'theme_active_icon.png': 'preferences/light_theme',
    'theme_inactive_icon.png': 'preferences/dark_theme',
    'tips_icon.png': 'payment/bonus',
    'traffic_offline_icon.png': 'location/traffic_offline',
    'traffic_online_icon.png': 'location/traffic_online',
    'warning.png': 'safety/warning',
    'weather_icon.png': 'preferences/rain',
    'return_icon.png': 'safety/return',
    'm_icon_2.png': 'mobility/waiting',
    'm_icon_3.png': 'navigation/refresh',
    'outline_add_icon.png': 'navigation/plus',
    'map.png': 'location/map',
    'licence_card.png': 'driver/driver_license',
}


def _pixels(im):
    getter = getattr(im, 'get_flattened_data', None) or im.getdata
    return list(getter())


def _opaque_mean(im):
    px = [p for p in _pixels(im) if p[3] > 128]
    if not px:
        return None
    n = len(px)
    return tuple(sum(p[i] for p in px) / n for i in range(3))


def role_colour(path):
    """Pick the new colour from the dominant colour of the legacy icon."""
    mean = _opaque_mean(Image.open(path).convert('RGBA'))
    if mean is None:
        return BLACK
    h, s, v = colorsys.rgb_to_hsv(*(c / 255.0 for c in mean))
    if s < 0.18:
        if v > 0.85:
            return WHITE
        return BLACK if v < 0.45 else GREY
    deg = h * 360
    if 150 <= deg <= 200:
        return ORANGE
    if deg < 15 or deg >= 330:
        return RED
    if 15 <= deg < 30:
        return ORANGE
    if 30 <= deg < 70:
        return AMBER
    if 70 <= deg < 150:
        return GREEN
    return BLUE


def render_icon(svg, out, size, colour):
    w, h = size
    side = min(w, h)
    with tempfile.NamedTemporaryFile(suffix='.png') as tmp:
        subprocess.run(['rsvg-convert', '-w', str(side), '-h', str(side), '-a', svg, '-o', tmp.name], check=True)
        glyph = Image.open(tmp.name).convert('RGBA')
    tinted = Image.new('RGBA', glyph.size, colour + (0,))
    tinted.putalpha(glyph.getchannel('A'))
    canvas = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    canvas.paste(tinted, ((w - glyph.size[0]) // 2, (h - glyph.size[1]) // 2), tinted)
    canvas.save(out, optimize=True)


def shift_teal_rgb(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
    if not (TEAL_RANGE[0] <= h <= TEAL_RANGE[1]) or s < 0.12:
        return None
    v = min(1.0, v / TEAL_REF_VALUE)
    nr, ng, nb = colorsys.hsv_to_rgb(ORANGE_HUE, s, v)
    return int(round(nr * 255)), int(round(ng * 255)), int(round(nb * 255))


def shift_teal_image(path):
    im = Image.open(path)
    mode = im.mode
    rgba = im.convert('RGBA')
    data = _pixels(rgba)
    changed = False
    cache = {}
    out = []
    for r, g, b, a in data:
        key = (r, g, b)
        if key not in cache:
            cache[key] = shift_teal_rgb(r, g, b)
        new = cache[key]
        if new is not None and a > 0:
            out.append(new + (a,))
            changed = True
        else:
            out.append((r, g, b, a))
    if not changed:
        return False
    rgba.putdata(out)
    if path.lower().endswith(('.jpg', '.jpeg')) or mode == 'RGB':
        rgba.convert('RGB').save(path, quality=92)
    else:
        rgba.save(path, optimize=True)
    return True


def shift_teal_svg(path):
    text = open(path, encoding='utf-8').read()

    def repl(m):
        hexv = m.group(1)
        r, g, b = int(hexv[0:2], 16), int(hexv[2:4], 16), int(hexv[4:6], 16)
        new = shift_teal_rgb(r, g, b)
        return m.group(0) if new is None else '#%02X%02X%02X' % new

    new_text = re.sub(r'#([0-9A-Fa-f]{6})\b', repl, text)
    if new_text != text:
        open(path, 'w', encoding='utf-8').write(new_text)
        return True
    return False


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    kit = os.path.join(sys.argv[1], 'assets', 'icons', 'black')
    rendered = 0
    for legacy, icon in ICON_MAP.items():
        path = os.path.join('assets', 'image', legacy)
        if not os.path.exists(path):
            continue
        svg = os.path.join(kit, icon + '.svg')
        size = Image.open(path).size
        render_icon(svg, path, size, role_colour(path))
        rendered += 1
    shifted = 0
    for path in sorted(glob.glob('assets/image/*')):
        if os.path.basename(path) in ICON_MAP or not path.lower().endswith(('.png', '.jpg', '.jpeg')):
            continue
        shifted += shift_teal_image(path)
    for path in sorted(glob.glob('assets/svg/*.svg')):
        shifted += shift_teal_svg(path)
    print(f'icons re-rendered from kit: {rendered}; legacy assets recoloured: {shifted}')


if __name__ == '__main__':
    main()
