#!/usr/bin/env python3
"""
Deterministic asset and BMFont generator for SN Carbon (fr970, 454x454 AMOLED).

Generates:
- resources/drawables/dial_bg.png (454x454 static carbon + X-frame + SN logo + backlit bars + ticks + panels)
- resources/drawables/launcher_icon.png (65x65)
- resources/drawables/colon_glow.png (28x72 RGBA glowing red colon)
- resources/drawables/icon_*.png (alarm, notif, steps, heart, stress)
- resources/drawables/weather_*.png (9 weather states, 28x22 RGBA)
- resources/fonts/clock_active.{fnt,png} (86px bold rounded condensed digits 0-9)
- resources/fonts/clock_aod.{fnt,png} (86px hollow <=3px outline digits 0-9)
- resources/fonts/ui_text.{fnt,png} (13px cap-height UI text incl. Polish diacritics)
- resources/fonts/ui_text_aod.{fnt,png} (11px cap-height thin <=1.5px stroke UI text for AOD)
"""

import math
import os
import subprocess
import tempfile
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DRAWABLES_DIR = os.path.join(ROOT_DIR, "resources", "drawables")
FONTS_DIR = os.path.join(ROOT_DIR, "resources", "fonts")

SN_LOGO_SVG = "/home/cbt/Work/GitHub/sn-logo/svg/sn-logo-white-on-transparent.svg"
FONT_CLOCK = "/home/cbt/.Garmin/ConnectIQ/Fonts/Bionic_Bold.ttf"
FONT_UI = "/usr/share/fonts/noto/NotoSans-Bold.ttf"
FONT_UI_AOD = "/usr/share/fonts/noto/NotoSans-Thin.ttf"

SIZE = 454
CX = 227.0
CY = 227.0
SS = 4  # 4x supersampling for crisp anti-aliased rendering


def ensure_dirs():
    os.makedirs(DRAWABLES_DIR, exist_ok=True)
    os.makedirs(FONTS_DIR, exist_ok=True)


def extract_sn_logo_masks(target_size: int):
    """
    Rasterize SN logo SVG with only white letters (#layer-white) at high resolution
    by hiding #layer-red, then positioning to match concept-reference.jpg.
    """
    with open(SN_LOGO_SVG, "r", encoding="utf-8") as f:
        svg_text = f.read()

    svg_white_only = svg_text.replace('id="layer-red"', 'id="layer-red" display="none"')

    with tempfile.TemporaryDirectory() as tmpdir:
        tmp_svg = os.path.join(tmpdir, "sn_white.svg")
        tmp_png = os.path.join(tmpdir, "sn_white.png")
        with open(tmp_svg, "w", encoding="utf-8") as f:
            f.write(svg_white_only)
        subprocess.run(
            ["rsvg-convert", "-w", "1254", "-h", "1254", tmp_svg, "-o", tmp_png],
            check=True,
        )
        raw = Image.open(tmp_png).convert("RGBA")

    # In 1254x1254 SVG coordinates:
    # White SN spans x=[321..931] (w=610), y=[280..938] (h=658).
    # In concept-reference.jpg (454 space): S top-left x=131.5, N right x=298, y=[68..248].
    scale_454 = 0.2735
    full_w = int(round(1254 * scale_454 * (target_size / SIZE)))
    scaled = raw.resize((full_w, full_w), Image.LANCZOS)

    ss_fac = target_size / SIZE
    ox = int(round((131.5 - 321 * scale_454) * ss_fac))
    oy = int(round((68.0 - 280 * scale_454) * ss_fac))

    canvas = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
    canvas.paste(scaled, (ox, oy), scaled)
    return canvas.split()[3]


def make_carbon_weave(size: int, ss: int) -> np.ndarray:
    """
    Generate tactile 2x2 twill carbon-fiber weave (~7px tow pitch -> 14px twill block)
    with directional satin highlights and radial vignette matching concept-reference.jpg.
    """
    tile_px = 7 * ss  # 7px per tow at 1x -> 28px at 4x SS
    period = 4 * tile_px

    y_idx, x_idx = np.mgrid[0:size, 0:size]
    u = (x_idx % tile_px) / float(tile_px)
    v = (y_idx % tile_px) / float(tile_px)

    bx = (x_idx // tile_px) % 4
    by = (y_idx // tile_px) % 4
    is_weft = ((bx - by) % 4) < 2

    weft_profile = np.sin(np.pi * v) ** 0.72
    warp_profile = np.sin(np.pi * u) ** 0.72

    rng = np.random.default_rng(42)
    weft_noise = rng.normal(0.0, 0.035, (period, period))
    warp_noise = rng.normal(0.0, 0.035, (period, period))
    wn = weft_noise[y_idx % period, (x_idx // 2) % period]
    vn = warp_noise[(y_idx // 2) % period, x_idx % period]

    weft_val = (14.0 + 36.0 * weft_profile) * (0.88 + 0.12 * np.cos(math.pi * (u - 0.32))) + wn * 18.0
    warp_val = (9.0 + 21.0 * warp_profile) * (0.86 + 0.14 * np.cos(math.pi * (v - 0.32))) + vn * 14.0

    seam_u = np.minimum(u, 1.0 - u)
    seam_v = np.minimum(v, 1.0 - v)
    seam_fade = np.clip(np.minimum(seam_u, seam_v) * 8.5, 0.32, 1.0)

    base = np.where(is_weft, weft_val, warp_val) * seam_fade
    base = np.clip(base, 4.0, 66.0)

    rgb = np.zeros((size, size, 3), dtype=np.float32)
    rgb[:, :, 0] = base * 0.94
    rgb[:, :, 1] = base * 0.98
    rgb[:, :, 2] = base * 1.06

    cx = size / 2.0
    cy = size / 2.0
    dx = (x_idx - cx) / (198.0 * ss)
    dy = (y_idx - cy) / (198.0 * ss)
    r_norm = np.sqrt(dx * dx + dy * dy)
    vignette = np.clip(1.06 - 0.60 * (r_norm ** 1.75), 0.36, 1.06)

    light = 1.0 + 0.16 * np.clip(1.0 - np.hypot(dx + 0.25, dy + 0.35), 0.0, 1.0)
    rgb *= (vignette * light)[:, :, None]

    return np.clip(rgb, 0, 255)


def draw_rounded_line_aa(draw: ImageDraw.ImageDraw, p0, p1, width: float, fill):
    draw.line([p0, p1], fill=fill, width=int(round(width)))
    r = width / 2.0
    for p in (p0, p1):
        draw.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=fill)


def draw_centered_arc(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, start_clock_deg: float, end_clock_deg: float, width: float, fill, step_deg: float = 0.5):
    """
    Draw a rounded-cap circular arc centered strictly on radius `r` (avoiding PIL arc's inward-only width bug).
    Angles are clockwise from 12 o'clock.
    """
    pts = []
    n = max(2, int(math.ceil(abs(end_clock_deg - start_clock_deg) / step_deg)))
    for i in range(n + 1):
        t = i / float(n)
        deg = start_clock_deg + t * (end_clock_deg - start_clock_deg)
        rad = math.radians(deg)
        pts.append((cx + r * math.sin(rad), cy - r * math.cos(rad)))
    draw.line(pts, fill=fill, width=int(round(width)), joint="curve")
    cap_r = width / 2.0
    for p in (pts[0], pts[-1]):
        draw.ellipse([p[0] - cap_r, p[1] - cap_r, p[0] + cap_r, p[1] + cap_r], fill=fill)


def build_dial_bg():
    photoreal_src = os.path.join(ROOT_DIR, "assets", "dial_bg_clean_raw.jpg")
    if os.path.isfile(photoreal_src):
        src = Image.open(photoreal_src).convert("RGB")
        cropped = src.crop((139, 139, 885, 885))
        dial = cropped.resize((SIZE, SIZE), Image.LANCZOS)
        yy, xx = np.mgrid[0:SIZE, 0:SIZE]
        dist = np.hypot(xx - (SIZE / 2.0 - 0.5), yy - (SIZE / 2.0 - 0.5))
        alpha = np.clip((SIZE / 2.0 + 0.2) - dist, 0.0, 1.0)
        arr = np.array(dial, dtype=np.float32) * alpha[:, :, None]
        dial_out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")
        dial_out.save(os.path.join(DRAWABLES_DIR, "dial_bg.png"), optimize=True)
        return

    W = SIZE * SS
    C = W / 2.0

    # 1. Carbon weave inside r <= 199
    carbon_rgb = make_carbon_weave(W, SS)
    canvas = Image.fromarray(carbon_rgb.astype(np.uint8), "RGB").convert("RGBA")

    y_idx, x_idx = np.mgrid[0:W, 0:W]
    dist_px = np.hypot(x_idx - C, y_idx - C) / float(SS)

    inner_mask = Image.fromarray(
        (np.clip((199.5 - dist_px) * 1.5, 0.0, 1.0) * 255).astype(np.uint8), "L"
    )
    bg = Image.new("RGBA", (W, W), (0, 0, 0, 255))
    bg.paste(canvas, (0, 0), inner_mask)

    # 2. Diagonal Structural X-Frame (±40 deg from horizontal, width ~28px)
    xframe_mask = Image.new("L", (W, W), 0)
    xf_draw = ImageDraw.Draw(xframe_mask)
    beam_w = 28.0 * SS
    half_len = 220.0 * SS
    for ang_deg in (40.0, -40.0):
        rad = math.radians(ang_deg)
        dx = math.cos(rad) * half_len
        dy = math.sin(rad) * half_len
        xf_draw.line([(C - dx, C - dy), (C + dx, C + dy)], fill=255, width=int(round(beam_w)))

    xf_clip = Image.fromarray(
        (np.clip((197.5 - dist_px) * 1.5, 0.0, 1.0) * 255).astype(np.uint8), "L"
    )
    xframe_mask = ImageChops.multiply(xframe_mask, xf_clip)

    xf_shadow = xframe_mask.filter(ImageFilter.GaussianBlur(radius=4.5 * SS))
    shadow_layer = Image.new("RGBA", (W, W), (0, 0, 0, 200))
    bg = Image.composite(
        Image.alpha_composite(bg, Image.composite(shadow_layer, Image.new("RGBA", (W, W), (0, 0, 0, 0)), xf_shadow)),
        bg,
        xf_shadow,
    )

    rng = np.random.default_rng(7)
    streak = rng.normal(0.0, 2.4, (W, 1))
    diag_grad = 30.0 + 16.0 * (1.0 - (y_idx / float(W))) + np.broadcast_to(streak, (W, W))
    eroded = xframe_mask.filter(ImageFilter.MinFilter(size=2 * SS + 1))
    bevel_edge = ImageChops.subtract(xframe_mask, eroded)
    bevel_arr = np.array(bevel_edge, dtype=np.float32) / 255.0

    xf_rgb = np.zeros((W, W, 3), dtype=np.float32)
    xf_rgb[:, :, 0] = diag_grad * 0.96 + bevel_arr * 42.0
    xf_rgb[:, :, 1] = diag_grad * 1.00 + bevel_arr * 45.0
    xf_rgb[:, :, 2] = diag_grad * 1.06 + bevel_arr * 52.0
    xf_img = Image.fromarray(np.clip(xf_rgb, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    bg.paste(xf_img, (0, 0), xframe_mask)

    # 3. 4 Backlit Red Vertical Bars (behind SN metallic letters)
    bars_spec = [
        (220.5, 99.0, 148.0),
        (237.5, 90.0, 166.0),
        (254.5, 81.0, 182.0),
        (272.5, 72.0, 198.0),
    ]
    glow_layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow_layer)
    for bx, yt, yb in bars_spec:
        draw_rounded_line_aa(glow_draw, (bx * SS, yt * SS), (bx * SS, yb * SS), 5.2 * SS, (225, 10, 10, 255))

    bloom_wide = glow_layer.filter(ImageFilter.GaussianBlur(radius=12.5 * SS))
    bloom_mid = glow_layer.filter(ImageFilter.GaussianBlur(radius=4.5 * SS))
    for b_img, alpha_mul in ((bloom_wide, 0.80), (bloom_mid, 0.92)):
        arr_b = np.array(b_img, dtype=np.float32)
        arr_b[:, :, 0] = np.clip(arr_b[:, :, 0] * 1.08, 0, 255)
        arr_b[:, :, 1] = arr_b[:, :, 1] * 0.22
        arr_b[:, :, 2] = arr_b[:, :, 2] * 0.22
        arr_b[:, :, 3] = np.clip(arr_b[:, :, 3] * alpha_mul, 0, 255)
        bg = Image.alpha_composite(bg, Image.fromarray(arr_b.astype(np.uint8), "RGBA"))

    bars_core = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    bc_draw = ImageDraw.Draw(bars_core)
    for bx, yt, yb in bars_spec:
        draw_rounded_line_aa(bc_draw, (bx * SS, yt * SS), (bx * SS, yb * SS), 3.4 * SS, (240, 18, 18, 255))
        draw_rounded_line_aa(bc_draw, (bx * SS, (yt + 0.8) * SS), (bx * SS, (yb - 0.8) * SS), 1.5 * SS, (255, 138, 128, 255))
    bg = Image.alpha_composite(bg, bars_core)

    # 4. Brushed Metallic SN Logo (in front of red bars)
    sn_mask = extract_sn_logo_masks(W)
    sn_shadow_mask = sn_mask.filter(ImageFilter.GaussianBlur(radius=3.5 * SS))
    sn_shadow = Image.new("RGBA", (W, W), (0, 0, 0, 225))
    sn_shadow_shift = ImageChops.offset(sn_shadow_mask, int(1.5 * SS), int(2.2 * SS))
    bg.paste(sn_shadow, (0, 0), sn_shadow_shift)

    v_streak = rng.normal(0.0, 5.0, (1, W))
    v_streak2 = rng.normal(0.0, 2.5, (W, W)) * 0.4
    metal_base = 122.0 - 42.0 * ((y_idx / float(W)) - 0.15) * 2.2 + np.broadcast_to(v_streak, (W, W)) + v_streak2

    sn_erode_1 = sn_mask.filter(ImageFilter.MinFilter(size=2 * SS + 1))
    sn_rim = ImageChops.subtract(sn_mask, sn_erode_1)
    sn_shift_tl = ImageChops.subtract(sn_mask, ImageChops.offset(sn_mask, int(1.2 * SS), int(1.2 * SS)))
    sn_shift_br = ImageChops.subtract(sn_mask, ImageChops.offset(sn_mask, -int(1.2 * SS), -int(1.2 * SS)))

    rim_tl_arr = np.array(sn_shift_tl, dtype=np.float32) / 255.0
    rim_br_arr = np.array(sn_shift_br, dtype=np.float32) / 255.0
    rim_all_arr = np.array(sn_rim, dtype=np.float32) / 255.0
    red_bounce = np.array(bloom_mid, dtype=np.float32)[:, :, 3] / 255.0

    sn_rgb = np.zeros((W, W, 3), dtype=np.float32)
    lum_m = metal_base + rim_tl_arr * 80.0 - rim_br_arr * 52.0 + rim_all_arr * 18.0
    sn_rgb[:, :, 0] = lum_m * 0.98 + red_bounce * 30.0
    sn_rgb[:, :, 1] = lum_m * 1.00
    sn_rgb[:, :, 2] = lum_m * 1.05
    sn_img = Image.fromarray(np.clip(sn_rgb, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    bg.paste(sn_img, (0, 0), sn_mask)

    # 5. Middle Bar (y = 297..334, clipped to r <= 196)
    mid_clip = Image.fromarray(
        (np.clip((196.5 - dist_px) * 1.5, 0.0, 1.0) * 255).astype(np.uint8), "L"
    )
    mid_band = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    mb_draw = ImageDraw.Draw(mid_band)
    mb_draw.rectangle([0, int(297 * SS), W, int(334 * SS)], fill=(12, 14, 18, 210))
    mb_draw.rectangle([0, int(299 * SS), W, int(311 * SS)], fill=(30, 34, 42, 85))
    mb_draw.rectangle([0, int(297 * SS), W, int(298.5 * SS)], fill=(138, 146, 160, 255))
    mb_draw.rectangle([0, int(298.5 * SS), W, int(299.5 * SS)], fill=(42, 46, 54, 255))
    mb_draw.rectangle([0, int(332.5 * SS), W, int(333.5 * SS)], fill=(45, 49, 58, 255))
    mb_draw.rectangle([0, int(333.5 * SS), W, int(335 * SS)], fill=(125, 134, 148, 255))
    mb_draw.line([(227 * SS, 305 * SS), (227 * SS, 326 * SS)], fill=(102, 108, 120, 240), width=int(1.2 * SS))

    mid_band_alpha = ImageChops.multiply(mid_band.split()[3], mid_clip)
    mid_band.putalpha(mid_band_alpha)
    bg = Image.alpha_composite(bg, mid_band)

    # 6. Bottom 3 Panels (y = 335..410, clipped to r <= 195)
    bot_clip = Image.fromarray(
        (np.clip((195.5 - dist_px) * 1.5, 0.0, 1.0) * 255).astype(np.uint8), "L"
    )
    bot_layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    bt_draw = ImageDraw.Draw(bot_layer)

    bt_draw.rounded_rectangle(
        [int(187 * SS), int(338 * SS), int(267 * SS), int(414 * SS)],
        radius=int(8 * SS),
        fill=(14, 16, 20, 200),
        outline=(104, 110, 124, 225),
        width=int(1.3 * SS),
    )
    bt_draw.rounded_rectangle(
        [int(52 * SS), int(338 * SS), int(183 * SS), int(418 * SS)],
        radius=int(10 * SS),
        fill=(12, 14, 18, 165),
        outline=(86, 92, 106, 190),
        width=int(1.2 * SS),
    )
    bt_draw.rounded_rectangle(
        [int(271 * SS), int(338 * SS), int(402 * SS), int(418 * SS)],
        radius=int(10 * SS),
        fill=(12, 14, 18, 165),
        outline=(86, 92, 106, 190),
        width=int(1.2 * SS),
    )

    # Center Panel ECG Grid (x = 192..262, y = 368..404)
    for gx in range(192, 263, 7):
        bt_draw.line([(gx * SS, 368 * SS), (gx * SS, 404 * SS)], fill=(62, 26, 28, 155), width=max(1, int(0.9 * SS)))
    for gy in range(368, 405, 7):
        bt_draw.line([(192 * SS, gy * SS), (262 * SS, gy * SS)], fill=(62, 26, 28, 155), width=max(1, int(0.9 * SS)))

    # Recessed Dark Arc Tracks strictly centered on r = 180
    r_arc = 180.0 * SS
    # Steps groove: clockwise 204..230 deg
    draw_centered_arc(bt_draw, C, C, r_arc, 204.0, 230.0, 8.5 * SS, (54, 58, 68, 225))
    draw_centered_arc(bt_draw, C, C, r_arc, 204.0, 230.0, 6.2 * SS, (20, 22, 27, 255))
    # Top-Right Battery groove: clockwise 34..78 deg
    draw_centered_arc(bt_draw, C, C, r_arc, 34.0, 78.0, 8.5 * SS, (54, 58, 68, 225))
    draw_centered_arc(bt_draw, C, C, r_arc, 34.0, 78.0, 6.2 * SS, (20, 22, 27, 255))

    # Right Panel Stress Base Ticks: 13 radial ticks at r=166..184, 132..162 deg (2.5 deg step)
    for i in range(13):
        deg = 132.0 + i * 2.5
        rad = math.radians(deg)
        p0 = (C + 166.0 * SS * math.sin(rad), C - 166.0 * SS * math.cos(rad))
        p1 = (C + 184.0 * SS * math.sin(rad), C - 184.0 * SS * math.cos(rad))
        draw_rounded_line_aa(bt_draw, p0, p1, 2.0 * SS, (62, 67, 76, 255))

    bot_alpha = ImageChops.multiply(bot_layer.split()[3], bot_clip)
    bot_layer.putalpha(bot_alpha)
    bg = Image.alpha_composite(bg, bot_layer)

    # 7. Outer Bezel & Perimeter Tick Ring (r = 198..227)
    ring_arr = np.zeros((W, W, 4), dtype=np.float32)
    t = np.clip((dist_px - 199.0) / 25.0, 0.0, 1.0)
    trough_lum = 5.0 + 9.0 * np.sin(np.pi * t)

    lip = np.exp(-((dist_px - 199.2) / 0.85) ** 2)
    angle_map = np.arctan2(y_idx - C, x_idx - C)
    tl_sheen = 1.0 + 0.45 * np.cos(angle_map + 0.75 * math.pi)
    rim = np.exp(-((dist_px - 225.5) / 0.75) ** 2) * tl_sheen

    bezel_lum = trough_lum + lip * 48.0 + rim * 42.0
    ring_alpha = np.where(dist_px <= 226.6, np.where(dist_px >= 197.5, 255.0, 0.0), 0.0)
    outer_clip = np.clip((226.7 - dist_px) * 2.0, 0.0, 1.0)
    ring_alpha *= outer_clip

    ring_arr[:, :, 0] = bezel_lum * 0.96
    ring_arr[:, :, 1] = bezel_lum * 0.98
    ring_arr[:, :, 2] = bezel_lum * 1.04
    ring_arr[:, :, 3] = ring_alpha
    bg = Image.alpha_composite(bg, Image.fromarray(np.clip(ring_arr, 0, 255).astype(np.uint8), "RGBA"))

    # Ticks on Perimeter Ring
    ticks_img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    tk_draw = ImageDraw.Draw(ticks_img)

    for k in range(240):
        deg = k * 1.5
        if abs(deg % 6.0) < 0.01:
            continue
        rad = math.radians(deg)
        p0 = (C + 211.0 * SS * math.sin(rad), C - 211.0 * SS * math.cos(rad))
        p1 = (C + 217.0 * SS * math.sin(rad), C - 217.0 * SS * math.cos(rad))
        tk_draw.line([p0, p1], fill=(72, 77, 86, 255), width=max(1, int(round(0.9 * SS))))

    for s in range(60):
        if s % 5 == 0:
            continue
        rad = math.radians(s * 6.0)
        p0 = (C + 209.0 * SS * math.sin(rad), C - 209.0 * SS * math.cos(rad))
        p1 = (C + 218.0 * SS * math.sin(rad), C - 218.0 * SS * math.cos(rad))
        tk_draw.line([p0, p1], fill=(128, 136, 148, 255), width=int(round(1.4 * SS)))

    red_hours = {0, 60, 120, 180, 240, 270, 300}
    maj_glow = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    mg_draw = ImageDraw.Draw(maj_glow)
    maj_core = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    mc_draw = ImageDraw.Draw(maj_core)

    for deg in range(0, 360, 30):
        rad = math.radians(deg)
        p0 = (C + 207.0 * SS * math.sin(rad), C - 207.0 * SS * math.cos(rad))
        p1 = (C + 219.0 * SS * math.sin(rad), C - 219.0 * SS * math.cos(rad))
        if deg in red_hours:
            draw_rounded_line_aa(mg_draw, p0, p1, 4.5 * SS, (185, 10, 10, 210))
            draw_rounded_line_aa(mc_draw, p0, p1, 3.1 * SS, (255, 58, 48, 255))
            draw_rounded_line_aa(mc_draw, p0, p1, 1.3 * SS, (255, 150, 140, 255))
        else:
            draw_rounded_line_aa(mg_draw, p0, p1, 4.0 * SS, (110, 118, 130, 130))
            draw_rounded_line_aa(mc_draw, p0, p1, 3.0 * SS, (226, 232, 240, 255))

    maj_glow = maj_glow.filter(ImageFilter.GaussianBlur(radius=2.8 * SS))
    bg = Image.alpha_composite(bg, ticks_img)
    bg = Image.alpha_composite(bg, maj_glow)
    bg = Image.alpha_composite(bg, maj_core)

    black_bg = Image.new("RGB", (W, W), (0, 0, 0))
    black_bg.paste(bg.convert("RGB"), (0, 0), bg.split()[3])

    out = black_bg.resize((SIZE, SIZE), Image.LANCZOS)
    out.save(os.path.join(DRAWABLES_DIR, "dial_bg.png"), optimize=True)


def build_launcher_icon():
    W = 65 * SS
    C = W / 2.0
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    r_disc = 31.0 * SS
    draw.ellipse([C - r_disc, C - r_disc, C + r_disc, C + r_disc], fill=(16, 18, 22, 255), outline=(72, 78, 88, 255), width=int(1.2 * SS))

    with tempfile.TemporaryDirectory() as tmpdir:
        tmp_png = os.path.join(tmpdir, "sn_full.png")
        subprocess.run(["rsvg-convert", "-w", str(W), "-h", str(W), SN_LOGO_SVG, "-o", tmp_png], check=True)
        logo = Image.open(tmp_png).convert("RGBA")

    bbox = logo.getbbox()
    logo_crop = logo.crop(bbox)
    target_box = int(46 * SS)
    logo_crop.thumbnail((target_box, target_box), Image.LANCZOS)
    px = (W - logo_crop.width) // 2
    py = (W - logo_crop.height) // 2
    img.paste(logo_crop, (px, py), logo_crop)

    out = img.resize((65, 65), Image.LANCZOS)
    out.save(os.path.join(DRAWABLES_DIR, "launcher_icon.png"), optimize=True)


def build_colon_glow():
    """28x72 RGBA glowing red colon sprite matching concept-reference.jpg."""
    w, h = 28, 72
    W, H = w * SS, h * SS
    cx = W / 2.0
    cy_top = (36 - 22) * SS
    cy_bot = (36 + 22) * SS

    bloom = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bdraw = ImageDraw.Draw(bloom)
    for cy in (cy_top, cy_bot):
        bdraw.rounded_rectangle(
            [cx - 6.8 * SS, cy - 7.5 * SS, cx + 6.8 * SS, cy + 7.5 * SS],
            radius=2.4 * SS,
            fill=(255, 22, 22, 255),
        )
    bloom_outer = bloom.filter(ImageFilter.GaussianBlur(radius=3.8 * SS))
    bloom_inner = bloom.filter(ImageFilter.GaussianBlur(radius=1.6 * SS))

    out_ss = Image.alpha_composite(bloom_outer, bloom_inner)

    core = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cdraw = ImageDraw.Draw(core)
    for cy in (cy_top, cy_bot):
        cdraw.rounded_rectangle(
            [cx - 6.0 * SS, cy - 6.8 * SS, cx + 6.0 * SS, cy + 6.8 * SS],
            radius=2.0 * SS,
            fill=(255, 34, 34, 255),
        )
        cdraw.rounded_rectangle(
            [cx - 4.2 * SS, cy - 5.0 * SS, cx + 4.2 * SS, cy + 5.0 * SS],
            radius=1.2 * SS,
            fill=(255, 222, 222, 255),
        )
    out_ss = Image.alpha_composite(out_ss, core)
    out = out_ss.resize((w, h), Image.LANCZOS)
    out.save(os.path.join(DRAWABLES_DIR, "colon_glow.png"), optimize=True)


def add_drop_shadow(img: Image.Image, offset=(0, 1), radius=1.2, alpha=160) -> Image.Image:
    sh = img.split()[3]
    sh_blur = sh.filter(ImageFilter.GaussianBlur(radius=radius * SS))
    dx, dy = int(offset[0] * SS), int(offset[1] * SS)
    sh_shifted = Image.new("L", img.size, 0)
    sh_shifted.paste(sh_blur, (dx, dy))
    black = Image.new("RGBA", img.size, (0, 0, 0, alpha))
    bg = Image.new("RGBA", img.size, (0, 0, 0, 0))
    bg.paste(black, (0, 0), sh_shifted)
    return Image.alpha_composite(bg, img)


def apply_vertical_metal_gradient(mask: Image.Image, top_rgb=(240, 244, 250), bot_rgb=(155, 162, 174)) -> Image.Image:
    w, h = mask.size
    y = np.linspace(0.0, 1.0, h)[:, None]
    arr = np.zeros((h, w, 4), dtype=np.uint8)
    for c in range(3):
        arr[:, :, c] = np.clip(top_rgb[c] * (1.0 - y) + bot_rgb[c] * y, 0, 255).astype(np.uint8)
    arr[:, :, 3] = np.array(mask, dtype=np.uint8)
    return Image.fromarray(arr, "RGBA")


def build_icons():
    # 1. icon_alarm.png (16x16)
    w, h = 16, 16
    W, H = w * SS, h * SS
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    cx, cy = 8 * SS, 8.6 * SS
    r = 5.2 * SS
    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=255, width=int(1.6 * SS))
    d.pieslice([1.5 * SS, 1.2 * SS, 6.2 * SS, 5.8 * SS], start=150, end=310, fill=255)
    d.pieslice([9.8 * SS, 1.2 * SS, 14.5 * SS, 5.8 * SS], start=230, end=30, fill=255)
    draw_rounded_line_aa(d, (cx, cy), (cx, cy - 3.0 * SS), 1.3 * SS, 255)
    draw_rounded_line_aa(d, (cx, cy), (cx + 2.1 * SS, cy + 1.5 * SS), 1.3 * SS, 255)
    draw_rounded_line_aa(d, (cx - 3.3 * SS, cy + 4.0 * SS), (cx - 4.6 * SS, cy + 5.7 * SS), 1.3 * SS, 255)
    draw_rounded_line_aa(d, (cx + 3.3 * SS, cy + 4.0 * SS), (cx + 4.6 * SS, cy + 5.7 * SS), 1.3 * SS, 255)
    img = add_drop_shadow(apply_vertical_metal_gradient(m))
    img.resize((w, h), Image.LANCZOS).save(os.path.join(DRAWABLES_DIR, "icon_alarm.png"), optimize=True)

    # 2. icon_notif.png (16x12)
    w, h = 16, 12
    W, H = w * SS, h * SS
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([1.0 * SS, 1.0 * SS, 15.0 * SS, 11.0 * SS], radius=1.5 * SS, fill=255)
    d.line([(1.4 * SS, 1.6 * SS), (8.0 * SS, 6.8 * SS), (14.6 * SS, 1.6 * SS)], fill=0, width=int(1.4 * SS))
    img = add_drop_shadow(apply_vertical_metal_gradient(m, (238, 242, 248), (168, 174, 185)))
    img.resize((w, h), Image.LANCZOS).save(os.path.join(DRAWABLES_DIR, "icon_notif.png"), optimize=True)

    # 3. icon_steps.png (16x16)
    w, h = 16, 16
    W, H = w * SS, h * SS
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    d.ellipse([2.4 * SS, 4.0 * SS, 6.6 * SS, 9.8 * SS], fill=255)
    d.ellipse([3.2 * SS, 10.6 * SS, 6.4 * SS, 13.8 * SS], fill=255)
    d.ellipse([8.8 * SS, 1.6 * SS, 13.0 * SS, 7.4 * SS], fill=255)
    d.ellipse([9.0 * SS, 8.2 * SS, 12.2 * SS, 11.4 * SS], fill=255)
    img = add_drop_shadow(apply_vertical_metal_gradient(m))
    img.resize((w, h), Image.LANCZOS).save(os.path.join(DRAWABLES_DIR, "icon_steps.png"), optimize=True)

    # 4. icon_heart.png (16x14)
    w, h = 16, 14
    W, H = w * SS, h * SS
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    d.ellipse([1.2 * SS, 1.0 * SS, 8.4 * SS, 8.0 * SS], fill=255)
    d.ellipse([7.6 * SS, 1.0 * SS, 14.8 * SS, 8.0 * SS], fill=255)
    d.polygon([(1.5 * SS, 5.4 * SS), (8.0 * SS, 13.0 * SS), (14.5 * SS, 5.4 * SS)], fill=255)
    img = add_drop_shadow(apply_vertical_metal_gradient(m, (255, 76, 76), (205, 12, 16)))
    img.resize((w, h), Image.LANCZOS).save(os.path.join(DRAWABLES_DIR, "icon_heart.png"), optimize=True)

    # 5. icon_stress.png (16x16)
    w, h = 16, 16
    W, H = w * SS, h * SS
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    d.ellipse([4.2 * SS, 1.0 * SS, 11.8 * SS, 8.6 * SS], fill=255)
    d.chord([1.8 * SS, 9.2 * SS, 14.2 * SS, 18.8 * SS], start=180, end=360, fill=255)
    d.polygon([
        (8.6 * SS, 2.2 * SS),
        (6.4 * SS, 5.1 * SS),
        (8.0 * SS, 5.1 * SS),
        (7.2 * SS, 7.5 * SS),
        (9.8 * SS, 4.5 * SS),
        (8.2 * SS, 4.5 * SS),
    ], fill=0)
    img = add_drop_shadow(apply_vertical_metal_gradient(m, (232, 236, 244), (138, 145, 156)))
    img.resize((w, h), Image.LANCZOS).save(os.path.join(DRAWABLES_DIR, "icon_stress.png"), optimize=True)


def draw_sun_layer(W, H, cx, cy, r_sun, ray_len=4.0, num_rays=8, skip_bottom_left=False):
    m_sun = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m_sun)
    d.ellipse([cx - r_sun, cy - r_sun, cx + r_sun, cy + r_sun], fill=255)
    for i in range(num_rays):
        ang = i * (2 * math.pi / num_rays)
        if skip_bottom_left and (0.4 * math.pi < ang < 1.15 * math.pi):
            continue
        p0 = (cx + (r_sun + 1.8 * SS) * math.cos(ang), cy + (r_sun + 1.8 * SS) * math.sin(ang))
        p1 = (cx + (r_sun + ray_len * SS) * math.cos(ang), cy + (r_sun + ray_len * SS) * math.sin(ang))
        draw_rounded_line_aa(d, p0, p1, 1.5 * SS, 255)
    return apply_vertical_metal_gradient(m_sun, (252, 232, 175), (218, 168, 72))


def draw_cloud_mask(W, H, ox=0.0, oy=0.0, scale=1.0):
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    s = SS * scale
    d.rounded_rectangle(
        [ox + 2.2 * s, oy + 11.2 * s, ox + 19.6 * s, oy + 19.2 * s],
        radius=4.0 * s,
        fill=255,
    )
    d.ellipse([ox + 2.0 * s, oy + 9.2 * s, ox + 10.0 * s, oy + 17.2 * s], fill=255)
    d.ellipse([ox + 6.0 * s, oy + 6.0 * s, ox + 15.2 * s, oy + 15.4 * s], fill=255)
    d.ellipse([ox + 12.2 * s, oy + 10.0 * s, ox + 19.8 * s, oy + 17.8 * s], fill=255)
    return m


def build_weather_icons():
    w, h = 28, 22
    W, H = w * SS, h * SS

    def save_wx(name, rgba):
        out = add_drop_shadow(rgba, offset=(0, 0.8), radius=1.0, alpha=185)
        out.resize((w, h), Image.LANCZOS).save(os.path.join(DRAWABLES_DIR, f"weather_{name}.png"), optimize=True)

    save_wx("clear", draw_sun_layer(W, H, 14 * SS, 11 * SS, 5.0 * SS, ray_len=3.6, num_rays=8))

    sun = draw_sun_layer(W, H, 18.2 * SS, 8.5 * SS, 4.1 * SS, ray_len=3.0, num_rays=8, skip_bottom_left=True)
    cm = draw_cloud_mask(W, H, ox=1.2 * SS, oy=1.5 * SS, scale=0.95)
    cloud = apply_vertical_metal_gradient(cm, (248, 250, 255), (156, 164, 178))
    cm_outline = cm.filter(ImageFilter.MaxFilter(size=2 * SS + 1))
    cloud_sep = Image.new("RGBA", (W, H), (14, 16, 20, 220))
    comp = sun.copy()
    comp.paste(cloud_sep, (0, 0), cm_outline)
    comp = Image.alpha_composite(comp, cloud)
    save_wx("partly_cloudy", comp)

    cm_back = draw_cloud_mask(W, H, ox=6.0 * SS, oy=0.8 * SS, scale=0.80)
    c_back = apply_vertical_metal_gradient(cm_back, (195, 202, 214), (112, 120, 134))
    cm_front = draw_cloud_mask(W, H, ox=1.5 * SS, oy=2.4 * SS, scale=0.95)
    c_front = apply_vertical_metal_gradient(cm_front, (248, 250, 255), (156, 164, 178))
    comp = c_back.copy()
    comp.paste(Image.new("RGBA", (W, H), (14, 16, 20, 200)), (0, 0), cm_front.filter(ImageFilter.MaxFilter(size=2 * SS + 1)))
    comp = Image.alpha_composite(comp, c_front)
    save_wx("cloudy", comp)

    cm = draw_cloud_mask(W, H, ox=4.2 * SS, oy=-0.4 * SS, scale=0.86)
    cloud = apply_vertical_metal_gradient(cm, (235, 240, 248), (138, 148, 164))
    rain_m = Image.new("L", (W, H), 0)
    rd = ImageDraw.Draw(rain_m)
    for rx in (8.8, 13.6, 18.4):
        draw_rounded_line_aa(rd, (rx * SS, 16.6 * SS), ((rx - 1.3) * SS, 20.0 * SS), 1.5 * SS, 255)
    rain = apply_vertical_metal_gradient(rain_m, (130, 205, 255), (60, 145, 235))
    save_wx("rain", Image.alpha_composite(cloud, rain))

    cm = draw_cloud_mask(W, H, ox=4.2 * SS, oy=-0.4 * SS, scale=0.86)
    cloud = apply_vertical_metal_gradient(cm, (205, 212, 224), (110, 118, 132))
    bolt_m = Image.new("L", (W, H), 0)
    bd = ImageDraw.Draw(bolt_m)
    bd.polygon([
        (15.2 * SS, 12.6 * SS),
        (11.6 * SS, 16.8 * SS),
        (14.2 * SS, 16.8 * SS),
        (12.4 * SS, 20.6 * SS),
        (17.4 * SS, 15.6 * SS),
        (14.6 * SS, 15.6 * SS),
    ], fill=255)
    bolt = apply_vertical_metal_gradient(bolt_m, (255, 235, 120), (255, 145, 40))
    save_wx("storm", Image.alpha_composite(cloud, bolt))

    cm = draw_cloud_mask(W, H, ox=4.2 * SS, oy=-0.4 * SS, scale=0.86)
    cloud = apply_vertical_metal_gradient(cm, (240, 245, 252), (150, 160, 176))
    snow_m = Image.new("L", (W, H), 0)
    sd = ImageDraw.Draw(snow_m)
    for sx, sy in ((8.8, 17.8), (14.0, 19.0), (19.0, 17.8)):
        r_s = 1.3 * SS
        sd.ellipse([sx * SS - r_s, sy * SS - r_s, sx * SS + r_s, sy * SS + r_s], fill=255)
    snow = apply_vertical_metal_gradient(snow_m, (235, 248, 255), (170, 220, 255))
    save_wx("snow", Image.alpha_composite(cloud, snow))

    fog_m = Image.new("L", (W, H), 0)
    fd = ImageDraw.Draw(fog_m)
    for fy, x0, x1 in ((6.0, 4.0, 22.0), (11.0, 2.5, 25.5), (16.0, 5.5, 23.5)):
        draw_rounded_line_aa(fd, (x0 * SS, fy * SS), (x1 * SS, fy * SS), 2.1 * SS, 255)
    save_wx("fog", apply_vertical_metal_gradient(fog_m, (232, 238, 246), (148, 156, 168)))

    wind_m = Image.new("L", (W, H), 0)
    wd = ImageDraw.Draw(wind_m)
    draw_rounded_line_aa(wd, (3.0 * SS, 7.5 * SS), (18.5 * SS, 7.5 * SS), 1.8 * SS, 255)
    wd.arc([15.5 * SS, 3.0 * SS, 21.5 * SS, 8.4 * SS], start=220, end=90, fill=255, width=int(1.8 * SS))
    draw_rounded_line_aa(wd, (2.0 * SS, 12.0 * SS), (23.5 * SS, 12.0 * SS), 1.8 * SS, 255)
    draw_rounded_line_aa(wd, (5.5 * SS, 16.5 * SS), (17.5 * SS, 16.5 * SS), 1.8 * SS, 255)
    wd.arc([14.5 * SS, 15.6 * SS, 20.5 * SS, 20.6 * SS], start=270, end=140, fill=255, width=int(1.8 * SS))
    save_wx("wind", apply_vertical_metal_gradient(wind_m, (236, 242, 250), (150, 160, 174)))

    unk_m = Image.new("L", (W, H), 0)
    ud = ImageDraw.Draw(unk_m)
    ud.ellipse([5.0 * SS, 2.0 * SS, 23.0 * SS, 20.0 * SS], outline=255, width=int(1.6 * SS))
    f_q = ImageFont.truetype(FONT_UI, int(12 * SS))
    ud.text((14 * SS, 11 * SS), "?", font=f_q, fill=255, anchor="mm")
    save_wx("unknown", apply_vertical_metal_gradient(unk_m, (220, 226, 236), (140, 148, 160)))


def render_bmfont_sheet(
    name: str,
    face: str,
    fnt_filename: str,
    png_filename: str,
    line_height: int,
    glyphs: dict,
    sheet_w: int,
    sheet_h: int,
):
    sheet = Image.new("L", (sheet_w, sheet_h), 0)
    entries = []
    cur_x = 1
    cur_y = 1
    row_h = 0

    for code in sorted(glyphs.keys()):
        g_img, xoff, yoff, xadv = glyphs[code]
        gw, gh = g_img.size
        if gw > 0 and gh > 0:
            if cur_x + gw + 2 > sheet_w:
                cur_x = 1
                cur_y += row_h + 2
                row_h = 0
            if cur_y + gh + 2 > sheet_h:
                raise RuntimeError(f"BMFont sheet overflow for {name}: {sheet_w}x{sheet_h}")
            sheet.paste(g_img, (cur_x, cur_y))
            entries.append((code, cur_x, cur_y, gw, gh, xoff, yoff, xadv))
            cur_x += gw + 2
            row_h = max(row_h, gh)
        else:
            entries.append((code, 0, 0, 0, 0, xoff, yoff, xadv))

    png_path = os.path.join(FONTS_DIR, png_filename)
    fnt_path = os.path.join(FONTS_DIR, fnt_filename)
    sheet.save(png_path, optimize=True)

    lines = [
        f'info face="{face}" size=-{line_height} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0',
        f"common lineHeight={line_height} base={line_height} scaleW={sheet_w} scaleH={sheet_h} pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0",
        f'page id=0 file="{png_filename}"',
        f"chars count={len(entries)}",
    ]
    for code, gx, gy, gw, gh, xoff, yoff, xadv in entries:
        lines.append(
            f"char id={code:<5d} x={gx:<5d} y={gy:<5d} width={gw:<5d} height={gh:<5d} "
            f"xoffset={xoff:<5d} yoffset={yoff:<5d} xadvance={xadv:<5d} page=0  chnl=15"
        )
    with open(fnt_path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")

    return {"chars": len(entries), "sheet": (sheet_w, sheet_h), "lineHeight": line_height}


def build_clock_fonts():
    """
    Build ClockActive (102px bold rounded condensed, tabular) and ClockAod (102px hollow outline, tabular)
    from identical digit silhouettes (Bionic_Bold.ttf calibrated to 102px cap height).
    """
    cap_h = 102
    ss_font = 4
    ttf = ImageFont.truetype(FONT_CLOCK, 136 * ss_font)
    tmp = Image.new("L", (400 * ss_font, 220 * ss_font), 0)
    td = ImageDraw.Draw(tmp)
    td.text((50 * ss_font, 20 * ss_font), "0", font=ttf, fill=255)
    bbox0 = tmp.getbbox()
    raw_h = bbox0[3] - bbox0[1]
    scale_y = (cap_h * ss_font) / float(raw_h)
    scale_x = scale_y * 0.96

    raw_active = {}
    raw_aod = {}
    max_tw = 0

    for ch in "0123456789":
        canvas = Image.new("L", (240 * ss_font, 240 * ss_font), 0)
        cd = ImageDraw.Draw(canvas)
        cd.text((30 * ss_font, 30 * ss_font), ch, font=ttf, fill=255)
        bb = canvas.getbbox()
        crop = canvas.crop(bb)

        tw_ss = max(1, int(round(crop.width * scale_x)))
        th_ss = cap_h * ss_font
        g_ss = crop.resize((tw_ss, th_ss), Image.LANCZOS)

        tw = max(1, int(round(tw_ss / float(ss_font))))
        max_tw = max(max_tw, tw)
        g_active = g_ss.resize((tw, cap_h), Image.LANCZOS)
        raw_active[ord(ch)] = (g_active, tw)

        pad = 4 * ss_font
        padded = Image.new("L", (tw_ss + 2 * pad, th_ss + 2 * pad), 0)
        padded.paste(g_ss, (pad, pad))
        arr_p = np.array(padded, dtype=np.float32)
        solid = Image.fromarray(np.clip((arr_p - 110.0) * 2.5, 0, 255).astype(np.uint8), "L")
        inner = solid.filter(ImageFilter.MinFilter(size=19))
        outline_ss = ImageChops.subtract(padded, inner)
        outline_crop = outline_ss.crop((pad, pad, pad + tw_ss, pad + th_ss))
        g_aod = outline_crop.resize((tw, cap_h), Image.LANCZOS)
        raw_aod[ord(ch)] = (g_aod, tw)

    # Strictly tabular monospaced advance so 1 is centered identically to all other digits
    tab_adv = max_tw + 6
    active_glyphs = {}
    aod_glyphs = {}
    for code, (g_img, tw) in raw_active.items():
        xoff = (tab_adv - tw) // 2
        active_glyphs[code] = (g_img, xoff, 0, tab_adv)
    for code, (g_img, tw) in raw_aod.items():
        xoff = (tab_adv - tw) // 2
        aod_glyphs[code] = (g_img, xoff, 0, tab_adv)

    s_act = render_bmfont_sheet("ClockActive", "ClockActive", "clock_active.fnt", "clock_active.png", cap_h, active_glyphs, 512, 320)
    s_aod = render_bmfont_sheet("ClockAod", "ClockAod", "clock_aod.fnt", "clock_aod.png", cap_h, aod_glyphs, 512, 320)
    return s_act, s_aod


def build_ui_font(name: str, font_path: str, fnt_file: str, png_file: str, cap_target: int):
    """
    Build proportional UI BMFont supporting ASCII caps/digits/symbols + Polish diacritics.
    Preserves true un-squished glyph proportions by placing baseline at base_pad_top + cap_target
    with line_h = 2 * base_pad_top + cap_target so A-Z 0-9 center dead-on under TEXT_JUSTIFY_VCENTER
    and all Polish diacritics (ŚÓŹŻĆŃĄĘ) fit cleanly with yoffset >= 0.
    """
    chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789ŚŹÓŁŻĆŃĄĘ°%:-+/. "
    ss_f = 4
    ttf = ImageFont.truetype(font_path, 48 * ss_f)

    tmp = Image.new("L", (200 * ss_f, 200 * ss_f), 0)
    td = ImageDraw.Draw(tmp)
    td.text((20 * ss_f, 40 * ss_f), "H", font=ttf, fill=255)
    bb_h = tmp.getbbox()
    h_top, h_bot = bb_h[1], bb_h[3]
    scale = (cap_target * ss_f) / float(h_bot - h_top)

    base_pad_top = max(3, int(math.ceil(0.32 * cap_target)))
    line_h = 2 * base_pad_top + cap_target

    glyphs = {}
    for ch in chars:
        if ch == " ":
            glyphs[32] = (Image.new("L", (0, 0), 0), 0, 0, max(3, int(round(cap_target * 0.36))))
            continue

        canvas = Image.new("L", (220 * ss_f, 220 * ss_f), 0)
        cd = ImageDraw.Draw(canvas)
        cd.text((20 * ss_f, 40 * ss_f), ch, font=ttf, fill=255)
        bb = canvas.getbbox()
        if bb is None:
            continue
        crop = canvas.crop(bb)

        rel_top = int(round((bb[1] - h_top) * scale / ss_f)) + base_pad_top
        gh = max(1, int(round(crop.height * scale / ss_f)))
        gw = max(1, int(round(crop.width * scale / ss_f)))

        # Clamp strictly into [0, line_h] without squishing glyph body
        yoff = max(0, rel_top)
        if yoff + gh > line_h:
            gh = max(1, line_h - yoff)

        g_img = crop.resize((gw, gh), Image.LANCZOS)
        if "Thin" in font_path:
            arr = np.array(g_img, dtype=np.float32)
            arr = np.clip(arr * 1.4, 0, 255)
            g_img = Image.fromarray(arr.astype(np.uint8), "L")

        adv_px = max(gw + 1, int(round(ttf.getlength(ch) * scale / ss_f)))
        glyphs[ord(ch)] = (g_img, 0, yoff, adv_px)

    return render_bmfont_sheet(name, name, fnt_file, png_file, line_h, glyphs, 384, 192)


def main():
    ensure_dirs()
    build_dial_bg()
    build_launcher_icon()
    build_colon_glow()
    build_icons()
    build_weather_icons()
    s_act, s_aod = build_clock_fonts()
    s_ui = build_ui_font("UiText", FONT_UI, "ui_text.fnt", "ui_text.png", cap_target=17)
    s_ui_aod = build_ui_font("UiTextAod", FONT_UI_AOD, "ui_text_aod.fnt", "ui_text_aod.png", cap_target=13)
    print("Generated SN Carbon assets:")
    print("  ClockActive:", s_act)
    print("  ClockAod:", s_aod)
    print("  UiText:", s_ui)
    print("  UiTextAod:", s_ui_aod)


if __name__ == "__main__":
    main()
