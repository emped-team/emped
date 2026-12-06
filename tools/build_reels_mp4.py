#!/usr/bin/env python3
"""[DEPRECATED — v1 Pillow Slideshow Retired 2026-12-06]

Per CEO P0 Directive (2026-12-06 16:38 KST), this v1 static-PNG slideshow builder is
officially DEPRECATED and replaced by the Remotion 4 v2 kinetic Reels factory in:
  - Tracked source : tools/reels_studio/
  - Render studio  : C:\\dev\\bioforge_reels\\
  - Delivery hook  : tools/send_delivery_report.py (Gmail button + Telegram sendVideo)

SAFETY CONSTITUTION (unchanged):
- NO AUTO-UPLOAD EVER: Never uploads to Instagram, YouTube, TikTok, or any public SNS.
- Local render -> site/assets/reels/ (Live Studio Screening Room) + optional CEO Telegram preview (sendVideo).
"""

from __future__ import annotations

import argparse
import datetime as dt
import html
import importlib.util
import json
import math
import os
import shutil
import subprocess
import sys
import urllib.error
import urllib.request
import uuid
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

sys.dont_write_bytecode = True

from PIL import Image, ImageChops, ImageDraw, ImageFont

REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_STORYBOARD = REPO_ROOT / "tools" / "reels_storyboards" / "pilot_01_combat_xray.json"
DEFAULT_OUT_MP4 = REPO_ROOT / "site" / "assets" / "reels" / "pilot_01_combat_xray_30s.mp4"
DEFAULT_SHOWCASE_JSON = REPO_ROOT / "site" / "data" / "reels_showcase.json"
DEFAULT_TMP_DIR = Path(r"C:\dev\emped_videos\reels_tmp")

UVX_CANDIDATES = [
    Path(r"C:\Users\wjdgu\.local\bin\uvx.exe"),
]
FFMPEG_CANDIDATES = [
    Path(r"C:\Users\wjdgu\AppData\Local\Microsoft\WinGet\Links\ffmpeg.exe"),
]
FFPROBE_CANDIDATES = [
    Path(r"C:\Users\wjdgu\AppData\Local\Microsoft\WinGet\Links\ffprobe.exe"),
]

KST = dt.timezone(dt.timedelta(hours=9))


def configure_utf8_console() -> None:
    for stream_name in ("stdout", "stderr"):
        stream = getattr(sys, stream_name, None)
        if stream is not None and hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def resolve_tool(candidates: List[Path], cmd_name: str) -> str:
    for path in candidates:
        if path.is_file():
            return str(path)
    found = shutil.which(cmd_name)
    if found:
        return found
    raise FileNotFoundError(f"Required tool '{cmd_name}' not found on system.")


def hex_to_rgb(hex_color: str) -> Tuple[int, int, int]:
    h = hex_color.strip().lstrip("#")
    if len(h) == 3:
        h = "".join(c * 2 for c in h)
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def hex_to_rgba(hex_color: str, alpha: int = 255) -> Tuple[int, int, int, int]:
    r, g, b = hex_to_rgb(hex_color)
    return (r, g, b, alpha)


def ease_out_cubic(x: float) -> float:
    x = max(0.0, min(1.0, x))
    return 1.0 - (1.0 - x) ** 3


def ease_in_out_sine(x: float) -> float:
    x = max(0.0, min(1.0, x))
    return 0.5 - 0.5 * math.cos(math.pi * x)


class FontBook:
    """Loads crisp Korean sans + monospace fonts with automatic fallback and caching."""

    def __init__(self) -> None:
        self._cache: Dict[Tuple[str, int, int], ImageFont.FreeTypeFont] = {}
        self.noto_vf = self._first_existing([
            Path(r"C:\Windows\Fonts\NotoSansKR-VF.ttf"),
            Path.home() / "AppData" / "Local" / "Microsoft" / "Windows" / "Fonts" / "NotoSansKR-VariableFont_wght.ttf",
        ])
        self.malgun_bold = self._first_existing([
            Path(r"C:\Windows\Fonts\malgunbd.ttf"),
            Path(r"C:\Windows\Fonts\malgun.ttf"),
        ])
        self.malgun_reg = self._first_existing([
            Path(r"C:\Windows\Fonts\malgun.ttf"),
            Path(r"C:\Windows\Fonts\malgunbd.ttf"),
        ])
        self.mono_bold = self._first_existing([
            Path.home() / "AppData" / "Local" / "Microsoft" / "Windows" / "Fonts" / "NanumGothicCoding-Bold.ttf",
            Path(r"C:\Windows\Fonts\malgunbd.ttf"),
            Path(r"C:\Windows\Fonts\consolab.ttf"),
        ])

    @staticmethod
    def _first_existing(paths: List[Path]) -> Optional[Path]:
        for p in paths:
            if p.is_file():
                return p
        return None

    def sans(self, size: int, weight: int = 700) -> ImageFont.FreeTypeFont:
        key = ("sans", size, weight)
        if key in self._cache:
            return self._cache[key]
        # Prefer NotoSansKR variable font when available for crisp editorial typography
        if self.noto_vf is not None:
            try:
                font = ImageFont.truetype(str(self.noto_vf), size=size)
                font.set_variation_by_axes([weight])
                self._cache[key] = font
                return font
            except Exception:
                pass
        fallback = self.malgun_bold if weight >= 650 else self.malgun_reg
        if fallback is None:
            raise RuntimeError("No Korean TrueType font found on Windows.")
        font = ImageFont.truetype(str(fallback), size=size)
        self._cache[key] = font
        return font

    def mono(self, size: int) -> ImageFont.FreeTypeFont:
        key = ("mono", size, 700)
        if key in self._cache:
            return self._cache[key]
        if self.mono_bold is None:
            return self.sans(size, 700)
        font = ImageFont.truetype(str(self.mono_bold), size=size)
        self._cache[key] = font
        return font

    def fit_sans(self, text: str, max_width: int, max_size: int, min_size: int = 24, weight: int = 800) -> ImageFont.FreeTypeFont:
        for sz in range(max_size, min_size - 1, -2):
            font = self.sans(sz, weight=weight)
            bbox = font.getbbox(text)
            if (bbox[2] - bbox[0]) <= max_width:
                return font
        return self.sans(min_size, weight=weight)


def make_rounded_mask(width: int, height: int, radius: int, supersample: int = 4) -> Image.Image:
    big = Image.new("L", (width * supersample, height * supersample), 0)
    draw = ImageDraw.Draw(big)
    draw.rounded_rectangle(
        (0, 0, width * supersample - 1, height * supersample - 1),
        radius=radius * supersample,
        fill=255,
    )
    return big.resize((width, height), Image.Resampling.LANCZOS)


def draw_vector_icon(kind: str, size: int, bg_hex: str) -> Image.Image:
    """Renders crisp anti-aliased 4x supersampled vector icon badges (ZERO emoji tofu!)."""
    s = 4
    w = size * s
    img = Image.new("RGBA", (w, w), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bg = hex_to_rgba(bg_hex, 255)
    d.rounded_rectangle((0, 0, w - 1, w - 1), radius=int(14 * s), fill=bg)
    white = (255, 255, 255, 255)

    cx = w // 2
    cy = w // 2
    if kind == "target":
        r_outer = int(w * 0.29)
        r_inner = int(w * 0.11)
        sw = max(4, int(w * 0.075))
        d.ellipse((cx - r_outer, cy - r_outer, cx + r_outer, cy + r_outer), outline=white, width=sw)
        d.ellipse((cx - r_inner, cy - r_inner, cx + r_inner, cy + r_inner), fill=white)
        arm = int(w * 0.40)
        gap = int(w * 0.20)
        d.line((cx - arm, cy, cx - gap, cy), fill=white, width=sw)
        d.line((cx + gap, cy, cx + arm, cy), fill=white, width=sw)
        d.line((cx, cy - arm, cx, cy - gap), fill=white, width=sw)
        d.line((cx, cy + gap, cx, cy + arm), fill=white, width=sw)
    elif kind == "cross":
        pad = int(w * 0.27)
        sw = max(5, int(w * 0.11))
        d.line((pad, pad, w - pad, w - pad), fill=white, width=sw)
        d.line((w - pad, pad, pad, w - pad), fill=white, width=sw)
        # Round caps via circles
        r = sw // 2
        for px, py in [(pad, pad), (w - pad, w - pad), (w - pad, pad), (pad, w - pad)]:
            d.ellipse((px - r, py - r, px + r, py + r), fill=white)
    elif kind == "bolt":
        pts = [
            (int(w * 0.56), int(w * 0.16)),
            (int(w * 0.28), int(w * 0.54)),
            (int(w * 0.49), int(w * 0.54)),
            (int(w * 0.42), int(w * 0.84)),
            (int(w * 0.72), int(w * 0.46)),
            (int(w * 0.51), int(w * 0.46)),
        ]
        d.polygon(pts, fill=white)
    elif kind == "check":
        sw = max(5, int(w * 0.11))
        p1 = (int(w * 0.24), int(w * 0.53))
        p2 = (int(w * 0.43), int(w * 0.72))
        p3 = (int(w * 0.77), int(w * 0.30))
        d.line([p1, p2, p3], fill=white, width=sw, joint="curve")
        r = sw // 2
        for px, py in (p1, p2, p3):
            d.ellipse((px - r, py - r, px + r, py + r), fill=white)
    else:
        r = int(w * 0.22)
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=white)

    return img.resize((size, size), Image.Resampling.LANCZOS)


def zoom_crop_image(
    src: Image.Image,
    target_w: int,
    target_h: int,
    zoom: float,
    focus_xy: Tuple[float, float] = (0.5, 0.5),
) -> Image.Image:
    """Smooth cover-fit zoom & pan crop without black bars or distortion."""
    sw, sh = src.size
    target_aspect = target_w / float(target_h)
    src_aspect = sw / float(sh)

    if src_aspect >= target_aspect:
        base_h = float(sh)
        base_w = base_h * target_aspect
    else:
        base_w = float(sw)
        base_h = base_w / target_aspect

    z = max(1.0, float(zoom))
    crop_w = base_w / z
    crop_h = base_h / z

    fx, fy = focus_xy
    cx = sw * fx
    cy = sh * fy

    x0 = max(0.0, min(sw - crop_w, cx - crop_w * 0.5))
    y0 = max(0.0, min(sh - crop_h, cy - crop_h * 0.5))
    box = (x0, y0, x0 + crop_w, y0 + crop_h)
    return src.resize((target_w, target_h), resample=Image.Resampling.BICUBIC, box=box)


def build_base_background(width: int, height: int, bg_hex: str) -> Image.Image:
    """Creates Obsidian dark background with subtle central lift and precision dot grid."""
    base_rgb = hex_to_rgb(bg_hex)
    img = Image.new("RGB", (width, height), base_rgb)
    draw = ImageDraw.Draw(img)

    # Subtle radial-like banded vertical lift behind viewport (fast & zero banding noise)
    lift_bands = [
        (360, 1420, (14, 17, 25)),
        (450, 1290, (17, 21, 32)),
        (520, 1180, (20, 25, 38)),
    ]
    for y0, y1, col in lift_bands:
        draw.rounded_rectangle((28, y0, width - 28, y1), radius=48, fill=col)

    # Subtle dot matrix inside safe content zone
    dot_col = (29, 35, 51)
    for y in range(256, 1510, 40):
        for x in range(44, width - 40, 40):
            draw.rectangle((x, y, x + 2, y + 2), fill=dot_col)

    return img


def draw_text_centered(
    draw: ImageDraw.ImageDraw,
    center_x: int,
    y: int,
    text: str,
    font: ImageFont.FreeTypeFont,
    fill: Tuple[int, ...],
) -> Tuple[int, int, int, int]:
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    tx = int(center_x - tw / 2 - bbox[0])
    ty = int(y - bbox[1])
    draw.text((tx, ty), text, font=font, fill=fill)
    return (tx + bbox[0], ty + bbox[1], tx + bbox[2], ty + bbox[3])


def draw_top_tag_pill(canvas: Image.Image, text: str, accent_hex: str, fonts: FontBook, x: int = 18, y: int = 18) -> None:
    overlay = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    font = fonts.sans(22, weight=700)
    bbox = d.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    pad_x = 18
    pad_y = 10
    dot_space = 20
    pw = tw + pad_x * 2 + dot_space
    ph = th + pad_y * 2
    d.rounded_rectangle(
        (x, y, x + pw, y + ph),
        radius=ph // 2,
        fill=(11, 13, 19, 224),
        outline=hex_to_rgba(accent_hex, 230),
        width=2,
    )
    dot_r = 5
    dot_cx = x + pad_x + dot_r
    dot_cy = y + ph // 2
    d.ellipse((dot_cx - dot_r, dot_cy - dot_r, dot_cx + dot_r, dot_cy + dot_r), fill=hex_to_rgba(accent_hex, 255))
    tx = x + pad_x + dot_space - bbox[0]
    ty = y + (ph - th) // 2 - bbox[1]
    d.text((tx, ty), text, font=font, fill=(248, 250, 252, 255))
    canvas.alpha_composite(overlay)


class BeatVisualRenderer:
    """Renders 980x680 animated visual viewports for every storyboard beat type."""

    VIEWPORT_W = 980
    VIEWPORT_H = 680

    def __init__(self, fonts: FontBook) -> None:
        self.fonts = fonts
        self._img_cache: Dict[str, Image.Image] = {}
        self._mask_card = make_rounded_mask(self.VIEWPORT_W, self.VIEWPORT_H, radius=24)
        self._mask_sub_dual = make_rounded_mask(468, 286, radius=16)
        self._tsv_verified_count: Dict[str, int] = {}

    def _load_image(self, path_str: str) -> Image.Image:
        if path_str not in self._img_cache:
            p = Path(path_str)
            if not p.is_file():
                p_rel = REPO_ROOT / path_str
                if p_rel.is_file():
                    p = p_rel
                else:
                    raise FileNotFoundError(f"Visual asset not found: {path_str}")
            self._img_cache[path_str] = Image.open(p).convert("RGB")
        return self._img_cache[path_str]

    def _verify_tsv_rows(self, tsv_path: str) -> int:
        if tsv_path not in self._tsv_verified_count:
            p = Path(tsv_path)
            if p.is_file():
                lines = [ln for ln in p.read_text(encoding="utf-8", errors="replace").splitlines() if ln.strip()]
                self._tsv_verified_count[tsv_path] = max(0, len(lines) - 1)
            else:
                self._tsv_verified_count[tsv_path] = 0
        return self._tsv_verified_count[tsv_path]

    def render_viewport(
        self,
        visual: Dict[str, Any],
        accent_hex: str,
        progress: float,
        beat_elapsed_sec: float,
        beat_duration_sec: float,
    ) -> Image.Image:
        vtype = visual["type"]
        if vtype == "xray_frame":
            raw = self._render_xray_frame(visual, accent_hex, progress)
        elif vtype == "gameplay_callout":
            raw = self._render_gameplay_callout(visual, accent_hex, progress)
        elif vtype == "ranked_tsv_card":
            raw = self._render_ranked_tsv_card(visual, accent_hex, progress, beat_elapsed_sec)
        elif vtype == "sequence":
            raw = self._render_sequence(visual, accent_hex, beat_elapsed_sec, beat_duration_sec)
        elif vtype == "scoreboard_showcase":
            raw = self._render_scoreboard_showcase(visual, accent_hex, progress)
        else:
            raise ValueError(f"Unsupported visual type: {vtype}")
        return raw.convert("RGB")

    def _render_xray_frame(self, visual: Dict[str, Any], accent_hex: str, progress: float) -> Image.Image:
        W, H = self.VIEWPORT_W, self.VIEWPORT_H
        top_tag = visual.get("top_tag")
        hdr_h = 52 if top_tag else 0
        bar_h = 122
        img_h = H - hdr_h - bar_h  # 506px clean X-Ray image window

        src = self._load_image(visual["image"])
        trim_top = float(visual.get("trim_top_frac", 0.0))
        trim_bot = float(visual.get("trim_bottom_frac", 0.0))
        if trim_top > 0.0 or trim_bot > 0.0:
            sw, sh = src.size
            y0_t = int(round(sh * trim_top))
            y1_t = int(round(sh * (1.0 - trim_bot)))
            src = src.crop((0, y0_t, sw, max(y0_t + 32, y1_t)))

        z0 = float(visual.get("zoom_start", 1.0))
        z1 = float(visual.get("zoom_end", 1.06))
        zoom = z0 + (z1 - z0) * ease_in_out_sine(progress)
        focus = tuple(visual.get("focus_xy", [0.5, 0.5]))

        cropped = zoom_crop_image(src, W, img_h, zoom, (float(focus[0]), float(focus[1])))
        card = Image.new("RGBA", (W, H), (16, 19, 28, 255))
        d = ImageDraw.Draw(card)

        # Clean dedicated header strip (prevents overlapping engine raw debug text!)
        if top_tag:
            d.rectangle((0, 0, W, hdr_h), fill=(19, 23, 35, 255))
            d.rectangle((0, hdr_h - 2, W, hdr_h), fill=(42, 51, 74, 255))
            d.ellipse((24, (hdr_h - 12) // 2, 36, (hdr_h + 12) // 2), fill=hex_to_rgba(accent_hex, 255))
            tfont = self.fonts.fit_sans(top_tag, max_width=W - 190, max_size=23, min_size=18, weight=800)
            tbb = d.textbbox((0, 0), top_tag, font=tfont)
            d.text((48 - tbb[0], (hdr_h - (tbb[3] - tbb[1])) // 2 - tbb[1]), top_tag, font=tfont, fill=(241, 245, 249, 255))
            ortho_lbl = "ORTHO 0-4m"
            ofont = self.fonts.mono(19)
            obb = d.textbbox((0, 0), ortho_lbl, font=ofont)
            d.text((W - 24 - (obb[2] - obb[0]) - obb[0], (hdr_h - (obb[3] - obb[1])) // 2 - obb[1]), ortho_lbl, font=ofont, fill=(148, 163, 184, 255))

        card.paste(cropped.convert("RGBA"), (0, hdr_h))

        d = ImageDraw.Draw(card)
        bar_y = hdr_h + img_h
        # Accent divider between X-Ray image and bottom telemetry strip
        d.rectangle((0, bar_y, W, bar_y + 2), fill=hex_to_rgba(accent_hex, 220))

        # Primary metric line
        metric_text = visual.get("metric_primary", "")
        if metric_text:
            m_font = self.fonts.fit_sans(metric_text, max_width=W - 48, max_size=30, min_size=22, weight=800)
            draw_text_centered(d, W // 2, bar_y + 20, metric_text, m_font, (248, 250, 252, 255))

        # Color-coded legend row
        legend_items = visual.get("legend_items", [])
        if legend_items:
            l_font = self.fonts.sans(21, weight=600)
            item_widths: List[Tuple[int, str, str]] = []
            gap_item = 26
            dot_d = 12
            dot_gap = 9
            total_w = 0
            for idx, item in enumerate(legend_items):
                lbl = item["label"]
                bb = d.textbbox((0, 0), lbl, font=l_font)
                w_item = dot_d + dot_gap + (bb[2] - bb[0])
                item_widths.append((w_item, item["color"], lbl))
                total_w += w_item + (gap_item if idx > 0 else 0)

            cur_x = (W - total_w) // 2
            row_y = bar_y + 72
            for w_item, col_hex, lbl in item_widths:
                d.ellipse(
                    (cur_x, row_y + 7, cur_x + dot_d, row_y + 7 + dot_d),
                    fill=hex_to_rgba(col_hex, 255),
                )
                bb = d.textbbox((0, 0), lbl, font=l_font)
                d.text((cur_x + dot_d + dot_gap - bb[0], row_y - bb[1]), lbl, font=l_font, fill=(203, 213, 225, 255))
                cur_x += w_item + gap_item

        return card

    def _render_gameplay_callout(self, visual: Dict[str, Any], accent_hex: str, progress: float) -> Image.Image:
        W, H = self.VIEWPORT_W, self.VIEWPORT_H
        img_h = 508
        panel_h = H - img_h  # 172px red-accented telemetry callout panel

        src = self._load_image(visual["image"])
        z0 = float(visual.get("zoom_start", 1.25))
        z1 = float(visual.get("zoom_end", 1.40))
        zoom = z0 + (z1 - z0) * ease_in_out_sine(progress)
        focus = tuple(visual.get("focus_xy", [0.5, 0.52]))

        cropped = zoom_crop_image(src, W, img_h, zoom, (float(focus[0]), float(focus[1])))
        card = Image.new("RGBA", (W, H), (22, 16, 22, 255))
        card.paste(cropped.convert("RGBA"), (0, 0))

        # Subtle dark gradient vignette along bottom of gameplay frame for crisp transition
        grad = Image.new("RGBA", (W, 56), (0, 0, 0, 0))
        gd = ImageDraw.Draw(grad)
        for dy in range(56):
            alpha = int(190 * (dy / 55.0) ** 1.6)
            gd.line((0, dy, W, dy), fill=(22, 16, 22, alpha))
        card.alpha_composite(grad, (0, img_h - 56))

        top_tag = visual.get("top_tag")
        if top_tag:
            draw_top_tag_pill(card, top_tag, accent_hex, self.fonts, x=18, y=16)

        d = ImageDraw.Draw(card)
        d.rectangle((0, img_h, W, img_h + 3), fill=hex_to_rgba(accent_hex, 240))

        # Callout title
        ctitle = visual.get("callout_title", "")
        if ctitle:
            tf = self.fonts.fit_sans(ctitle, max_width=W - 56, max_size=24, min_size=19, weight=700)
            draw_text_centered(d, W // 2, img_h + 18, ctitle, tf, (252, 165, 165, 255))

        # 3 bold metric chips
        chips = visual.get("callout_chips", [])
        if chips:
            n = len(chips)
            pad_x = 24
            gap = 16
            chip_w = (W - pad_x * 2 - gap * (n - 1)) // n
            chip_y = img_h + 62
            chip_h = 92
            lbl_font = self.fonts.sans(20, weight=600)
            val_font = self.fonts.mono(34)

            for idx, chip in enumerate(chips):
                cx0 = pad_x + idx * (chip_w + gap)
                col = hex_to_rgba(chip.get("color", accent_hex), 255)
                d.rounded_rectangle(
                    (cx0, chip_y, cx0 + chip_w, chip_y + chip_h),
                    radius=14,
                    fill=(30, 21, 28, 255),
                    outline=col,
                    width=2,
                )
                draw_text_centered(d, cx0 + chip_w // 2, chip_y + 13, chip["label"], lbl_font, (226, 232, 240, 255))
                draw_text_centered(d, cx0 + chip_w // 2, chip_y + 44, chip["value"], val_font, col)

        return card

    def _render_ranked_tsv_card(
        self,
        visual: Dict[str, Any],
        accent_hex: str,
        progress: float,
        elapsed_sec: float,
    ) -> Image.Image:
        W, H = self.VIEWPORT_W, self.VIEWPORT_H
        if visual.get("tsv_path"):
            self._verify_tsv_rows(visual["tsv_path"])

        card = Image.new("RGBA", (W, H), (14, 17, 26, 255))
        d = ImageDraw.Draw(card)

        # Header terminal strip
        hdr_h = 68
        d.rectangle((0, 0, W, hdr_h), fill=(22, 27, 42, 255))
        d.rectangle((0, hdr_h, W, hdr_h + 2), fill=(46, 56, 82, 255))
        # Window dots
        for i, dc in enumerate(((239, 68, 68, 255), (245, 158, 11, 255), (34, 197, 94, 255))):
            dx = 26 + i * 24
            d.ellipse((dx, 26, dx + 14, 40), fill=dc)

        hdr_text = visual.get("header", "GATE 1 · ranked.tsv")
        hfont = self.fonts.fit_sans(hdr_text, max_width=W - 140, max_size=26, min_size=20, weight=800)
        bb = d.textbbox((0, 0), hdr_text, font=hfont)
        d.text((112 - bb[0], (hdr_h - (bb[3] - bb[1])) // 2 - bb[1]), hdr_text, font=hfont, fill=(248, 250, 252, 255))

        rows = visual.get("rows", [])
        footer_h = 58
        body_top = hdr_h + 18
        body_h = H - hdr_h - footer_h - 32
        row_gap = 12
        n_rows = max(1, len(rows))
        row_h = (body_h - row_gap * (n_rows - 1)) // n_rows

        bar_anim = ease_out_cubic(min(1.0, elapsed_sec / 0.75))
        rank_font = self.fonts.mono(25)
        skill_font = self.fonts.sans(25, weight=700)
        sub_font = self.fonts.sans(19, weight=600)
        metric_font = self.fonts.mono(26)

        for idx, row in enumerate(rows):
            ry = body_top + idx * (row_h + row_gap)
            is_hl = bool(row.get("highlight", False))
            col_rgb = hex_to_rgb(row.get("color", accent_hex))
            # Subtle animated pulse on highlighted target row
            if is_hl:
                pulse = 0.5 + 0.5 * math.sin(elapsed_sec * 6.0)
                fill_row = (22, 34, 52, 255)
                border_col = (
                    int(col_rgb[0] * (0.75 + 0.25 * pulse)),
                    int(col_rgb[1] * (0.75 + 0.25 * pulse)),
                    int(col_rgb[2] * (0.75 + 0.25 * pulse)),
                    255,
                )
                border_w = 3
            else:
                fill_row = (21, 26, 39, 255)
                border_col = (40, 49, 72, 255)
                border_w = 1

            d.rounded_rectangle((22, ry, W - 22, ry + row_h), radius=14, fill=fill_row, outline=border_col, width=border_w)

            # Rank pill (crisp dark tinted fill + bright colored outline + high-contrast rank text!)
            pill_x0, pill_y0, pill_x1, pill_y1 = 36, ry + 16, 112, ry + row_h - 16
            pill_bg = (
                int(18 + col_rgb[0] * 0.16),
                int(22 + col_rgb[1] * 0.16),
                int(32 + col_rgb[2] * 0.16),
                255,
            )
            d.rounded_rectangle((pill_x0, pill_y0, pill_x1, pill_y1), radius=10, fill=pill_bg, outline=(*col_rgb, 235), width=2)
            rbb = d.textbbox((0, 0), row["rank"], font=rank_font)
            r_h = rbb[3] - rbb[1]
            draw_text_centered(d, (pill_x0 + pill_x1) // 2, pill_y0 + (pill_y1 - pill_y0 - r_h) // 2, row["rank"], rank_font, (*col_rgb, 255))

            # Skill name + sub tag
            sk_x = 130
            bb_sk = d.textbbox((0, 0), row["skill"], font=skill_font)
            d.text((sk_x - bb_sk[0], ry + 14 - bb_sk[1]), row["skill"], font=skill_font, fill=(248, 250, 252, 255))

            # Animated bar underneath skill name
            bar_x0 = sk_x
            bar_x1 = 684
            bar_y0 = ry + row_h - 28
            bar_y1 = ry + row_h - 14
            d.rounded_rectangle((bar_x0, bar_y0, bar_x1, bar_y1), radius=7, fill=(32, 40, 58, 255))
            ratio = float(row.get("ratio", 0.5))
            # Stagger bar reveal slightly per row
            row_anim = ease_out_cubic(max(0.0, min(1.0, (elapsed_sec - idx * 0.08) / 0.55)))
            fill_w = max(14, int((bar_x1 - bar_x0) * ratio * max(row_anim, 0.12 * bar_anim)))
            d.rounded_rectangle((bar_x0, bar_y0, bar_x0 + fill_w, bar_y1), radius=7, fill=(*col_rgb, 255))

            # Right metric & sub label
            mx_right = W - 40
            m_txt = row["metric"]
            bb_m = d.textbbox((0, 0), m_txt, font=metric_font)
            d.text((mx_right - (bb_m[2] - bb_m[0]) - bb_m[0], ry + 14 - bb_m[1]), m_txt, font=metric_font, fill=(*col_rgb, 255))

            sub_txt = row.get("sub", "")
            if sub_txt:
                bb_s = d.textbbox((0, 0), sub_txt, font=sub_font)
                sub_col = (125, 211, 252, 255) if is_hl else (148, 163, 184, 255)
                d.text((mx_right - (bb_s[2] - bb_s[0]) - bb_s[0], ry + row_h - 36 - bb_s[1]), sub_txt, font=sub_font, fill=sub_col)

        # Footer strip
        fy0 = H - footer_h
        d.rectangle((0, fy0, W, H), fill=(19, 25, 38, 255))
        d.rectangle((0, fy0, W, fy0 + 2), fill=(40, 50, 74, 255))
        ftxt = visual.get("footer", "99기술 전수 스윕 · 0토큰")
        ffont = self.fonts.fit_sans(ftxt, max_width=W - 48, max_size=22, min_size=18, weight=700)
        draw_text_centered(d, W // 2, fy0 + 16, ftxt, ffont, (74, 222, 128, 255))

        return card

    def _render_sequence(
        self,
        visual: Dict[str, Any],
        accent_hex: str,
        beat_elapsed_sec: float,
        beat_duration_sec: float,
    ) -> Image.Image:
        subcuts = visual["subcuts"]
        weights = [float(sc.get("weight", 1.0)) for sc in subcuts]
        w_sum = sum(weights) or 1.0
        cf = float(visual.get("crossfade_sec", 0.28))

        intervals: List[Tuple[float, float, Dict[str, Any]]] = []
        cursor = 0.0
        for sc, wt in zip(subcuts, weights):
            dur = beat_duration_sec * (wt / w_sum)
            intervals.append((cursor, cursor + dur, sc))
            cursor += dur

        t = max(0.0, min(beat_duration_sec, beat_elapsed_sec))
        active_idx = len(intervals) - 1
        for i, (s0, s1, _) in enumerate(intervals):
            if t < s1 or i == len(intervals) - 1:
                active_idx = i
                break

        s0, s1, sc = intervals[active_idx]
        local_dur = max(0.001, s1 - s0)
        local_t = max(0.0, t - s0)
        local_prog = min(1.0, local_t / local_dur)
        cur_img = self._render_subcut(sc, accent_hex, local_prog, local_t)

        # Smooth crossfade into next subcut at boundary
        if active_idx > 0 and local_t < cf:
            prev_s0, prev_s1, prev_sc = intervals[active_idx - 1]
            prev_dur = max(0.001, prev_s1 - prev_s0)
            prev_img = self._render_subcut(prev_sc, accent_hex, 1.0, prev_dur)
            alpha = ease_in_out_sine(local_t / cf)
            return Image.blend(prev_img.convert("RGBA"), cur_img.convert("RGBA"), alpha)

        return cur_img

    def _render_subcut(self, sc: Dict[str, Any], accent_hex: str, progress: float, elapsed_sec: float) -> Image.Image:
        st = sc["type"]
        if st == "ranked_tsv_card":
            return self._render_ranked_tsv_card(sc, accent_hex, progress, elapsed_sec)
        if st == "xray_frame":
            return self._render_xray_frame(sc, accent_hex, progress)
        if st == "gameplay_callout":
            return self._render_gameplay_callout(sc, accent_hex, progress)
        raise ValueError(f"Unsupported subcut type: {st}")

    def _render_scoreboard_showcase(self, visual: Dict[str, Any], accent_hex: str, progress: float) -> Image.Image:
        W, H = self.VIEWPORT_W, self.VIEWPORT_H
        top_h = 348
        card = Image.new("RGBA", (W, H), (14, 17, 26, 255))
        d = ImageDraw.Draw(card)

        # Eyebrow header
        eyebrow = visual.get("eyebrow", "GODOT 4.7 COMBAT X-RAY")
        efont = self.fonts.fit_sans(eyebrow, max_width=W - 48, max_size=22, min_size=18, weight=700)
        draw_text_centered(d, W // 2, 22, eyebrow, efont, (148, 163, 184, 255))

        # 3 KPI Cards
        kpis = visual.get("kpis", [])
        n = max(1, len(kpis))
        pad_x = 24
        gap = 16
        tile_w = (W - pad_x * 2 - gap * (n - 1)) // n
        tile_y = 64
        tile_h = 166
        lbl_font = self.fonts.sans(22, weight=700)

        for idx, kpi in enumerate(kpis):
            tx0 = pad_x + idx * (tile_w + gap)
            col = hex_to_rgba(kpi.get("color", accent_hex), 255)
            d.rounded_rectangle(
                (tx0, tile_y, tx0 + tile_w, tile_y + tile_h),
                radius=18,
                fill=(21, 26, 40, 255),
                outline=(45, 56, 82, 255),
                width=2,
            )
            # Top colored accent bar inside tile
            d.rounded_rectangle((tx0 + 26, tile_y + 14, tx0 + tile_w - 26, tile_y + 21), radius=4, fill=col)

            v_txt = kpi["value"]
            vfont = self.fonts.fit_sans(v_txt, max_width=tile_w - 28, max_size=46, min_size=30, weight=800)
            draw_text_centered(d, tx0 + tile_w // 2, tile_y + 44, v_txt, vfont, col)
            draw_text_centered(d, tx0 + tile_w // 2, tile_y + 114, kpi["label"], lbl_font, (226, 232, 240, 255))

        # Before -> After comparison ribbon (optically balanced spacing)
        rib_y0 = 250
        rib_y1 = 318
        d.rounded_rectangle((pad_x, rib_y0, W - pad_x, rib_y1), radius=14, fill=(18, 25, 37, 255), outline=(44, 62, 85, 255), width=2)
        r_left = visual.get("ribbon_left", "")
        r_right = visual.get("ribbon_right", "")
        rfont = self.fonts.sans(22, weight=700)
        bb_l = d.textbbox((0, 0), r_left, font=rfont)
        bb_r = d.textbbox((0, 0), r_right, font=rfont)
        left_x0 = pad_x + 24
        left_x1 = left_x0 + (bb_l[2] - bb_l[0])
        right_x1 = W - pad_x - 24
        right_x0 = right_x1 - (bb_r[2] - bb_r[0])
        arrow_cx = (left_x1 + right_x0) // 2
        d.text((left_x0 - bb_l[0], rib_y0 + 21 - bb_l[1]), r_left, font=rfont, fill=(248, 113, 113, 255))
        draw_text_centered(d, arrow_cx, rib_y0 + 18, "→", self.fonts.sans(28, weight=800), (148, 163, 184, 255))
        d.text((right_x0 - bb_r[0], rib_y0 + 21 - bb_r[1]), r_right, font=rfont, fill=(74, 222, 128, 255))

        # Bottom dual genuine HeroCraft captures
        shot_y = top_h + 6
        shot_w = 468
        shot_h = 286
        shot_gap = 16
        left_x = (W - (shot_w * 2 + shot_gap)) // 2
        right_x = left_x + shot_w + shot_gap

        p_ease = ease_in_out_sine(progress)
        for sx, img_key, focus_key, zoom_key, tag_key in [
            (left_x, "left_image", "left_crop_focus", "left_zoom", "left_tag"),
            (right_x, "right_image", "right_crop_focus", "right_zoom", "right_tag"),
        ]:
            src = self._load_image(visual[img_key])
            z_pair = visual.get(zoom_key, [1.2, 1.32])
            z = float(z_pair[0]) + (float(z_pair[1]) - float(z_pair[0])) * p_ease
            f_pair = visual.get(focus_key, [0.5, 0.5])
            crop = zoom_crop_image(src, shot_w, shot_h, z, (float(f_pair[0]), float(f_pair[1]))).convert("RGBA")

            # Subtle dark caption gradient at bottom of each shot
            tag = visual.get(tag_key, "")
            if tag:
                cd = ImageDraw.Draw(crop)
                cd.rectangle((0, shot_h - 42, shot_w, shot_h), fill=(11, 13, 20, 210))
                tfont = self.fonts.sans(19, weight=700)
                draw_text_centered(cd, shot_w // 2, shot_h - 32, tag, tfont, (226, 232, 240, 255))

            card.paste(crop, (sx, shot_y), self._mask_sub_dual)
            d.rounded_rectangle((sx, shot_y, sx + shot_w, shot_y + shot_h), radius=16, outline=(58, 70, 98, 255), width=2)

        # Closing brand badge centered cleanly at top of dual showcase seam
        closing = visual.get("closing_badge", "BioForge × HeroCraft")
        if closing:
            bfont = self.fonts.sans(22, weight=800)
            bb = d.textbbox((0, 0), closing, font=bfont)
            bw = (bb[2] - bb[0]) + 40
            bh = 40
            bx0 = (W - bw) // 2
            by0 = shot_y - 16
            d.rounded_rectangle(
                (bx0, by0, bx0 + bw, by0 + bh),
                radius=bh // 2,
                fill=(11, 13, 20, 245),
                outline=hex_to_rgba(accent_hex, 240),
                width=2,
            )
            draw_text_centered(d, W // 2, by0 + 8, closing, bfont, (248, 250, 252, 255))

        return card


class ReelsComposer:
    """Composes full 1080x1920 frames with cached outer beat chrome + live viewport & progress bar."""

    def __init__(self, storyboard: Dict[str, Any], fonts: FontBook) -> None:
        self.sb = storyboard
        self.fonts = fonts
        self.W = int(storyboard["canvas"]["width"])
        self.H = int(storyboard["canvas"]["height"])
        self.fps = int(storyboard["canvas"]["fps"])
        self.base_bg = build_base_background(self.W, self.H, storyboard["canvas"]["bg_color"])
        self.vp_renderer = BeatVisualRenderer(fonts)
        self.vp_x = (self.W - BeatVisualRenderer.VIEWPORT_W) // 2  # 50
        self.vp_y = 486
        self.vp_mask = make_rounded_mask(BeatVisualRenderer.VIEWPORT_W, BeatVisualRenderer.VIEWPORT_H, radius=24)
        self._chrome_cache: Dict[int, Image.Image] = {}

    def _build_beat_chrome(self, beat_idx: int) -> Image.Image:
        if beat_idx in self._chrome_cache:
            return self._chrome_cache[beat_idx]

        beat = self.sb["beats"][beat_idx]
        accent_hex = beat["accent"]
        accent_rgb = hex_to_rgb(accent_hex)
        accent_rgba = (*accent_rgb, 255)

        frame = self.base_bg.copy().convert("RGBA")
        d = ImageDraw.Draw(frame)

        # 1. Top Pill Row (strictly inside safe_top_px >= 264)
        top_y = int(self.sb["canvas"].get("safe_top_px", 264)) + 4  # 268
        badge_text = self.sb.get("series_badge", "BIOFORGE TECH REEL #01 · RFC-004")
        bfont = self.fonts.sans(22, weight=700)
        bb = d.textbbox((0, 0), badge_text, font=bfont)
        bw = (bb[2] - bb[0]) + 54
        bh = 46
        d.rounded_rectangle((50, top_y, 50 + bw, top_y + bh), radius=bh // 2, fill=(21, 25, 37, 255), outline=(44, 53, 76, 255), width=2)
        d.ellipse((68, top_y + 17, 80, top_y + 29), fill=(229, 57, 45, 255))
        d.text((90 - bb[0], top_y + (bh - (bb[3] - bb[1])) // 2 - bb[1]), badge_text, font=bfont, fill=(226, 232, 240, 255))

        # Right beat label pill
        lbl_text = beat["label"]
        lfont = self.fonts.mono(21)
        lbb = d.textbbox((0, 0), lbl_text, font=lfont)
        lw = (lbb[2] - lbb[0]) + 34
        lx0 = self.W - 50 - lw
        d.rounded_rectangle((lx0, top_y, self.W - 50, top_y + bh), radius=bh // 2, fill=(21, 25, 37, 255), outline=accent_rgba, width=2)
        draw_text_centered(d, lx0 + lw // 2, top_y + 11, lbl_text, lfont, accent_rgba)

        # 2. Bold Headline Block (y = 342..460) with crisp 4x vector icon badge
        headline = beat["headline"]
        icon_size = 58
        icon_gap = 18
        hfont = self.fonts.fit_sans(headline, max_width=self.W - 110 - icon_size - icon_gap, max_size=70, min_size=46, weight=800)
        hbb = d.textbbox((0, 0), headline, font=hfont)
        hw = hbb[2] - hbb[0]
        hh = hbb[3] - hbb[1]
        total_hw = icon_size + icon_gap + hw
        start_x = (self.W - total_hw) // 2
        row_center_y = 394

        icon_img = draw_vector_icon(beat.get("icon", "target"), icon_size, accent_hex)
        frame.alpha_composite(icon_img, (start_x, row_center_y - icon_size // 2))
        d = ImageDraw.Draw(frame)
        d.text(
            (start_x + icon_size + icon_gap - hbb[0], row_center_y - hh // 2 - hbb[1]),
            headline,
            font=hfont,
            fill=(248, 250, 252, 255),
        )
        # Centered accent underline pill
        ul_w = min(220, max(130, total_hw // 3))
        d.rounded_rectangle(((self.W - ul_w) // 2, 448, (self.W + ul_w) // 2, 455), radius=4, fill=accent_rgba)

        # 3. Viewport drop shadow / outer frame ring (actual viewport pasted dynamically)
        vx0, vy0 = self.vp_x, self.vp_y
        vx1, vy1 = vx0 + BeatVisualRenderer.VIEWPORT_W, vy0 + BeatVisualRenderer.VIEWPORT_H
        d.rounded_rectangle((vx0 - 3, vy0 - 3, vx1 + 3, vy1 + 3), radius=26, fill=(10, 12, 18, 255), outline=(48, 58, 84, 255), width=3)

        # 4. Spoken Subtitle Card (y = 1198..1410, strictly well inside safe_bottom <= 1500)
        sub_x0, sub_y0, sub_x1, sub_y1 = 50, 1198, self.W - 50, 1410
        d.rounded_rectangle((sub_x0, sub_y0, sub_x1, sub_y1), radius=22, fill=(20, 24, 36, 255), outline=(44, 53, 76, 255), width=2)
        # Left vertical accent bar
        d.rounded_rectangle((sub_x0 + 18, sub_y0 + 26, sub_x0 + 28, sub_y1 - 26), radius=5, fill=accent_rgba)

        sub_lines = [ln.strip() for ln in beat["subtitle"].split("\n") if ln.strip()]
        max_sub_w = (sub_x1 - sub_x0) - 92
        longest = max(sub_lines, key=len) if sub_lines else ""
        sfont = self.fonts.fit_sans(longest, max_width=max_sub_w, max_size=40, min_size=28, weight=700)
        # Verify every line fits within max_sub_w
        for ln in sub_lines:
            cand = self.fonts.fit_sans(ln, max_width=max_sub_w, max_size=sfont.size, min_size=26, weight=700)
            if cand.size < sfont.size:
                sfont = cand

        line_heights = []
        for ln in sub_lines:
            lbb_i = d.textbbox((0, 0), ln, font=sfont)
            line_heights.append(lbb_i[3] - lbb_i[1])
        line_gap = 20
        total_sh = sum(line_heights) + line_gap * max(0, len(sub_lines) - 1)
        cur_y = sub_y0 + (sub_y1 - sub_y0 - total_sh) // 2
        text_center_x = sub_x0 + 20 + (sub_x1 - sub_x0 - 20) // 2
        for idx_l, ln in enumerate(sub_lines):
            col_l = (248, 250, 252, 255) if idx_l == 0 else (216, 224, 238, 255)
            draw_text_centered(d, text_center_x, cur_y, ln, sfont, col_l)
            cur_y += line_heights[idx_l] + line_gap

        # 5. Editorial brand footer (y = 1464..1494, <= 1500 safe margin!)
        footer_text = self.sb.get("brand_footer", "BIOFORGE × HEROCRAFT  ·  GODOT 4.7 FORWARD+")
        ffont = self.fonts.fit_sans(footer_text, max_width=self.W - 120, max_size=21, min_size=16, weight=700)
        draw_text_centered(d, self.W // 2, 1466, footer_text, ffont, (148, 163, 184, 255))

        out_rgb = frame.convert("RGB")
        self._chrome_cache[beat_idx] = out_rgb
        return out_rgb

    def render_frame(
        self,
        beat_idx: int,
        beat_elapsed_sec: float,
        beat_duration_sec: float,
    ) -> Image.Image:
        beat = self.sb["beats"][beat_idx]
        accent_rgb = hex_to_rgb(beat["accent"])
        frame = self._build_beat_chrome(beat_idx).copy()
        progress = max(0.0, min(1.0, beat_elapsed_sec / max(0.001, beat_duration_sec)))

        vp_img = self.vp_renderer.render_viewport(
            beat["visual"],
            beat["accent"],
            progress,
            beat_elapsed_sec,
            beat_duration_sec,
        )
        frame.paste(vp_img, (self.vp_x, self.vp_y), self.vp_mask)

        # Draw crisp outer rounded border + animated 4-segment progress bar
        d = ImageDraw.Draw(frame)
        vx0, vy0 = self.vp_x, self.vp_y
        vx1, vy1 = vx0 + BeatVisualRenderer.VIEWPORT_W, vy0 + BeatVisualRenderer.VIEWPORT_H
        d.rounded_rectangle((vx0, vy0, vx1, vy1), radius=24, outline=(56, 68, 96), width=2)

        # 4-segment progress track at y = 1434..1444 (strictly inside safe zone <= 1500)
        n_beats = len(self.sb["beats"])
        seg_gap = 12
        track_x0 = 50
        track_w = self.W - 100
        seg_w = (track_w - seg_gap * (n_beats - 1)) // n_beats
        py0, py1 = 1434, 1444
        for idx in range(n_beats):
            sx0 = track_x0 + idx * (seg_w + seg_gap)
            sx1 = sx0 + seg_w
            d.rounded_rectangle((sx0, py0, sx1, py1), radius=5, fill=(30, 36, 54))
            if idx < beat_idx:
                prev_col = hex_to_rgb(self.sb["beats"][idx]["accent"])
                d.rounded_rectangle((sx0, py0, sx1, py1), radius=5, fill=prev_col)
            elif idx == beat_idx:
                fill_w = max(10, int(seg_w * progress))
                d.rounded_rectangle((sx0, py0, sx0 + fill_w, py1), radius=5, fill=accent_rgb)

        return frame


def ffprobe_json(ffprobe_exe: str, media_path: Path) -> Dict[str, Any]:
    cmd = [
        ffprobe_exe,
        "-v", "error",
        "-print_format", "json",
        "-show_format",
        "-show_streams",
        str(media_path),
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", check=True)
    return json.loads(proc.stdout)


def ffprobe_duration(ffprobe_exe: str, media_path: Path) -> float:
    info = ffprobe_json(ffprobe_exe, media_path)
    return float(info["format"]["duration"])


def generate_beat_tts(
    uvx_exe: str,
    ffmpeg_exe: str,
    ffprobe_exe: str,
    storyboard: Dict[str, Any],
    tmp_dir: Path,
) -> Tuple[List[Dict[str, Any]], Path]:
    """Generates per-beat Korean neural voiceover MP3s, paces durations, and builds synchronized full WAV."""
    tts_cfg = storyboard.get("tts", {})
    voice = tts_cfg.get("voice", "ko-KR-InJoonNeural")
    rate = tts_cfg.get("rate", "+10%")
    fps = int(storyboard["canvas"]["fps"])
    sb_id = storyboard["id"]

    beat_timings: List[Dict[str, Any]] = []
    padded_wavs: List[Path] = []
    cursor_sec = 0.0

    for idx, beat in enumerate(storyboard["beats"]):
        mp3_path = tmp_dir / f"{sb_id}_{idx:02d}_{beat['id']}.mp3"
        trimmed_wav = tmp_dir / f"{sb_id}_{idx:02d}_{beat['id']}_trim.wav"
        wav_path = tmp_dir / f"{sb_id}_{idx:02d}_{beat['id']}_padded.wav"

        print(f"[TTS {idx + 1}/{len(storyboard['beats'])}] Generating {voice} ({rate}) for {beat['id']}...")
        cmd_tts = [
            uvx_exe,
            "--from", "edge-tts",
            "edge-tts",
            "--voice", voice,
            "--rate", rate,
            "--text", beat["narration"],
            "--write-media", str(mp3_path),
        ]
        subprocess.run(cmd_tts, check=True)

        # Strip edge-tts leading/trailing dead silence (<-45dB) so pauses are clean & exact (zero cut-off speech)
        trim_filter = (
            "aresample=44100,"
            "aformat=sample_fmts=fltp:channel_layouts=mono,"
            "silenceremove=start_periods=1:start_silence=0.04:start_threshold=-45dB,"
            "areverse,"
            "silenceremove=start_periods=1:start_silence=0.04:start_threshold=-45dB,"
            "areverse"
        )
        subprocess.run(
            [
                ffmpeg_exe,
                "-y",
                "-v", "error",
                "-i", str(mp3_path),
                "-af", trim_filter,
                "-ar", "44100",
                "-ac", "1",
                "-c:a", "pcm_s16le",
                str(trimmed_wav),
            ],
            check=True,
        )

        speech_dur = ffprobe_duration(ffprobe_exe, trimmed_wav)
        pad_before = float(beat.get("pad_before_sec", 0.12))
        pad_after = float(beat.get("pad_after_sec", 0.32))
        min_dur = float(beat.get("min_duration_sec", 3.0))

        raw_dur = max(min_dur, speech_dur + pad_before + pad_after)
        frame_count = int(math.ceil(raw_dur * fps))
        exact_dur = frame_count / float(fps)

        # Pad speech cleanly with exact delay and trailing silence so audio matches frame_count exactly
        delay_ms = int(round(pad_before * 1000))
        af_filter = (
            f"adelay={delay_ms}:all=1,"
            f"apad=whole_dur={exact_dur:.6f},"
            f"atrim=0:{exact_dur:.6f},"
            f"volume=1.18,"
            f"alimiter=limit=0.95"
        )
        cmd_wav = [
            ffmpeg_exe,
            "-y",
            "-v", "error",
            "-i", str(trimmed_wav),
            "-af", af_filter,
            "-ar", "44100",
            "-ac", "1",
            "-c:a", "pcm_s16le",
            str(wav_path),
        ]
        subprocess.run(cmd_wav, check=True)
        padded_wavs.append(wav_path)

        beat_timings.append({
            "index": idx + 1,
            "id": beat["id"],
            "label": beat["label"],
            "headline": beat["headline"],
            "subtitle": beat["subtitle"].replace("\n", " / "),
            "narration": beat["narration"],
            "speech_sec": round(speech_dur, 3),
            "start_sec": round(cursor_sec, 3),
            "end_sec": round(cursor_sec + exact_dur, 3),
            "duration_sec": round(exact_dur, 3),
            "frames": frame_count,
        })
        print(f"    speech={speech_dur:.2f}s -> beat={exact_dur:.2f}s ({frame_count} frames)")
        cursor_sec += exact_dur

    # Concatenate all padded beat WAVs into a single master WAV
    concat_list = tmp_dir / f"{sb_id}_audio_concat.txt"
    concat_lines = [f"file '{w.as_posix()}'" for w in padded_wavs]
    concat_list.write_text("\n".join(concat_lines) + "\n", encoding="utf-8")
    master_wav = tmp_dir / f"{sb_id}_master_audio.wav"
    subprocess.run(
        [
            ffmpeg_exe,
            "-y",
            "-v", "error",
            "-f", "concat",
            "-safe", "0",
            "-i", str(concat_list),
            "-c:a", "pcm_s16le",
            str(master_wav),
        ],
        check=True,
    )
    return beat_timings, master_wav


def encode_video_with_size_gate(
    ffmpeg_exe: str,
    composer: ReelsComposer,
    storyboard: Dict[str, Any],
    beat_timings: List[Dict[str, Any]],
    master_wav: Path,
    out_mp4: Path,
    poster_jpg: Path,
    tmp_dir: Path,
) -> int:
    """Pipes 1080x1920 30fps frames to FFmpeg, exports poster JPG, and guarantees < 2.8 MB MP4."""
    out_mp4.parent.mkdir(parents=True, exist_ok=True)
    poster_jpg.parent.mkdir(parents=True, exist_ok=True)

    enc = storyboard.get("encoding", {})
    max_bytes = int(enc.get("max_bytes", 2_800_000))
    crf_schedule = [int(c) for c in enc.get("crf_schedule", [25, 27, 29, 31])]
    preset = str(enc.get("preset", "slow"))
    audio_bitrate = str(enc.get("audio_bitrate", "96k"))
    audio_rate = str(enc.get("audio_rate", 44100))
    audio_channels = str(enc.get("audio_channels", 1))
    fps = composer.fps

    poster_cfg = storyboard.get("poster", {})
    poster_beat_idx = int(poster_cfg.get("beat_index", 0))
    poster_prog = float(poster_cfg.get("beat_progress", 0.45))
    poster_w = int(poster_cfg.get("width", 540))
    poster_h = int(poster_cfg.get("height", 960))
    poster_q = int(poster_cfg.get("jpeg_quality", 84))

    initial_crf = crf_schedule[0]
    first_pass_mp4 = tmp_dir / f"{storyboard['id']}_pass_crf{initial_crf}.mp4"

    cmd = [
        ffmpeg_exe,
        "-y",
        "-v", "error",
        "-f", "rawvideo",
        "-pix_fmt", "rgb24",
        "-s", f"{composer.W}x{composer.H}",
        "-r", str(fps),
        "-i", "pipe:0",
        "-i", str(master_wav),
        "-c:v", "libx264",
        "-pix_fmt", "yuv420p",
        "-profile:v", "high",
        "-crf", str(initial_crf),
        "-preset", preset,
        "-r", str(fps),
        "-movflags", "+faststart",
        "-c:a", "aac",
        "-b:a", audio_bitrate,
        "-ar", audio_rate,
        "-ac", audio_channels,
        "-shortest",
        str(first_pass_mp4),
    ]

    total_frames = sum(bt["frames"] for bt in beat_timings)
    print(f"[RENDER] Streaming {total_frames} frames ({composer.W}x{composer.H}@{fps}fps, CRF={initial_crf}) to FFmpeg...")
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    assert proc.stdin is not None

    poster_saved = False
    try:
        for b_idx, bt in enumerate(beat_timings):
            n_frames = bt["frames"]
            b_dur = bt["duration_sec"]
            poster_frame_i = int(round(poster_prog * max(1, n_frames - 1)))
            for f_i in range(n_frames):
                elapsed = f_i / float(fps)
                img = composer.render_frame(b_idx, elapsed, b_dur)
                if b_idx == poster_beat_idx and f_i == poster_frame_i and not poster_saved:
                    poster = img.resize((poster_w, poster_h), Image.Resampling.LANCZOS)
                    poster.save(poster_jpg, format="JPEG", quality=poster_q, optimize=True, progressive=True)
                    poster_saved = True
                proc.stdin.write(img.tobytes())
    finally:
        proc.stdin.close()

    rc = proc.wait()
    if rc != 0:
        raise RuntimeError(f"FFmpeg render failed with exit code {rc}")

    final_src = first_pass_mp4
    used_crf = initial_crf
    size_bytes = final_src.stat().st_size
    print(f"[ENCODE] CRF={used_crf} -> {size_bytes:,} bytes ({size_bytes / 1_048_576:.2f} MB)")

    if size_bytes > max_bytes:
        for next_crf in crf_schedule[1:]:
            re_mp4 = tmp_dir / f"{storyboard['id']}_pass_crf{next_crf}.mp4"
            print(f"[SIZE-GATE] {size_bytes:,} > {max_bytes:,} bytes -> re-encoding at CRF={next_crf}...")
            subprocess.run(
                [
                    ffmpeg_exe,
                    "-y",
                    "-v", "error",
                    "-i", str(first_pass_mp4),
                    "-c:v", "libx264",
                    "-pix_fmt", "yuv420p",
                    "-profile:v", "high",
                    "-crf", str(next_crf),
                    "-preset", preset,
                    "-r", str(fps),
                    "-movflags", "+faststart",
                    "-c:a", "copy",
                    str(re_mp4),
                ],
                check=True,
            )
            final_src = re_mp4
            used_crf = next_crf
            size_bytes = final_src.stat().st_size
            print(f"[ENCODE] CRF={used_crf} -> {size_bytes:,} bytes ({size_bytes / 1_048_576:.2f} MB)")
            if size_bytes <= max_bytes:
                break

    if size_bytes > max_bytes:
        raise RuntimeError(f"Output MP4 still exceeds {max_bytes:,} bytes cap: {size_bytes:,} bytes")

    shutil.copy2(final_src, out_mp4)
    print(f"[OK] Saved MP4: {out_mp4} ({size_bytes:,} bytes) | Poster: {poster_jpg} ({poster_jpg.stat().st_size:,} bytes)")
    return used_crf


def probe_mp4_summary(ffprobe_exe: str, mp4_path: Path) -> Dict[str, Any]:
    info = ffprobe_json(ffprobe_exe, mp4_path)
    v_stream = next((s for s in info.get("streams", []) if s.get("codec_type") == "video"), {})
    a_stream = next((s for s in info.get("streams", []) if s.get("codec_type") == "audio"), {})
    fps_raw = v_stream.get("avg_frame_rate", "30/1")
    num, _, den = fps_raw.partition("/")
    fps_val = round(float(num) / float(den), 3) if den and float(den) != 0 else float(num or 30)
    size_bytes = mp4_path.stat().st_size
    return {
        "width": int(v_stream.get("width", 0)),
        "height": int(v_stream.get("height", 0)),
        "fps": fps_val,
        "duration_sec": round(float(info.get("format", {}).get("duration", 0.0)), 3),
        "video_codec": str(v_stream.get("codec_name", "")),
        "pixel_format": str(v_stream.get("pix_fmt", "")),
        "audio_codec": str(a_stream.get("codec_name", "")),
        "audio_sample_rate": int(a_stream.get("sample_rate", 0) or 0),
        "audio_channels": int(a_stream.get("channels", 0) or 0),
        "file_bytes": size_bytes,
        "file_mb": round(size_bytes / 1_048_576.0, 3),
    }


def write_showcase_json(
    showcase_path: Path,
    storyboard: Dict[str, Any],
    out_mp4: Path,
    poster_jpg: Path,
    probe: Dict[str, Any],
    beat_timings: List[Dict[str, Any]],
    used_crf: int,
    telegram_sent: bool = False,
    telegram_message_id: Optional[int] = None,
    telegram_sent_at: Optional[str] = None,
) -> None:
    showcase_path.parent.mkdir(parents=True, exist_ok=True)
    hashtags = list(storyboard.get("hashtags", []))
    hashtags_line = " ".join(hashtags)
    now_iso = dt.datetime.now(KST).isoformat(timespec="seconds")

    # Relative web paths from site/studio/ (matches site/data/sfx_audition.json convention)
    video_web_rel = f"../assets/reels/{out_mp4.name}"
    poster_web_rel = f"../assets/reels/{poster_jpg.name}"

    item = {
        "id": storyboard["id"],
        "rfc": storyboard.get("rfc", ""),
        "series_badge": storyboard.get("series_badge", ""),
        "title": storyboard["title"],
        "subtitle": storyboard.get("subtitle", ""),
        "status": "screening_ready",
        "auto_upload": False,
        "video": video_web_rel,
        "poster": poster_web_rel,
        "repo_video_path": out_mp4.relative_to(REPO_ROOT).as_posix() if out_mp4.is_relative_to(REPO_ROOT) else str(out_mp4),
        "repo_poster_path": poster_jpg.relative_to(REPO_ROOT).as_posix() if poster_jpg.is_relative_to(REPO_ROOT) else str(poster_jpg),
        "width": probe["width"],
        "height": probe["height"],
        "fps": probe["fps"],
        "duration_sec": probe["duration_sec"],
        "file_bytes": probe["file_bytes"],
        "file_mb": probe["file_mb"],
        "poster_bytes": poster_jpg.stat().st_size if poster_jpg.is_file() else 0,
        "video_codec": probe["video_codec"],
        "pixel_format": probe["pixel_format"],
        "audio_codec": probe["audio_codec"],
        "crf_used": used_crf,
        "voice": storyboard.get("tts", {}).get("voice", "ko-KR-InJoonNeural"),
        "tts_rate": storyboard.get("tts", {}).get("rate", "+10%"),
        "beats": beat_timings,
        "copyable_caption": storyboard.get("copyable_caption", ""),
        "hashtags": hashtags,
        "hashtags_line": hashtags_line,
        "telegram_preview_sent": bool(telegram_sent),
        "telegram_message_id": telegram_message_id,
        "telegram_sent_at": telegram_sent_at,
    }

    existing_items: List[Dict[str, Any]] = []
    if showcase_path.is_file():
        try:
            prev = json.loads(showcase_path.read_text(encoding="utf-8"))
            existing_items = [it for it in prev.get("items", []) if it.get("id") != item["id"]]
        except Exception:
            existing_items = []

    payload = {
        "schema_version": 1,
        "generated_at": now_iso,
        "auto_upload": False,
        "policy": "로컬 렌더링 · 스튜디오 시사실 게시 · 대표님 텔레그램 폰 시사 전용 (외부 SNS 자동 업로드 영구 OFF)",
        "items": [item] + existing_items,
    }
    showcase_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"[JSON] Updated showcase metadata: {showcase_path}")


def update_showcase_telegram_status(
    showcase_path: Path,
    reel_id: str,
    message_id: Optional[int],
    sent_at: str,
) -> None:
    if not showcase_path.is_file():
        return
    data = json.loads(showcase_path.read_text(encoding="utf-8"))
    data["generated_at"] = sent_at
    data["auto_upload"] = False
    for it in data.get("items", []):
        if it.get("id") == reel_id:
            it["telegram_preview_sent"] = True
            it["telegram_message_id"] = message_id
            it["telegram_sent_at"] = sent_at
            it["auto_upload"] = False
    showcase_path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"[JSON] Recorded telegram_preview_sent=true (message_id={message_id}) in {showcase_path}")


def load_telegram_credentials_via_helper() -> Tuple[Optional[str], Optional[str], str]:
    """Reuses load_credentials() directly from tools/send_telegram_hanjum.py without creating __pycache__."""
    helper_path = REPO_ROOT / "tools" / "send_telegram_hanjum.py"
    spec = importlib.util.spec_from_file_location("send_telegram_hanjum_helper", helper_path)
    if spec is None or spec.loader is None:
        raise RuntimeError(f"Failed to load credentials helper: {helper_path}")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    token, chat_id, source = mod.load_credentials()
    # Sanitize source description so it never contains secrets
    return token, chat_id, str(source)


def build_telegram_caption(storyboard: Dict[str, Any], probe: Dict[str, Any]) -> str:
    tg = storyboard.get("telegram_preview", {})
    header = tg.get("header", f"🎬 [BioForge Reels 시사] {storyboard['title']}")
    notice = tg.get("notice", "⚠️ 자동 업로드 OFF · 대표님 폰 시사 전용")
    hashtags_line = " ".join(storyboard.get("hashtags", [])[:8])
    lines = [
        f"<b>{html.escape(header)}</b>",
        "",
        f"• 스펙: <code>{probe['width']}×{probe['height']}</code> · <code>{probe['fps']:.0f}fps</code> · <code>{probe['duration_sec']:.1f}s</code> · <code>{probe['file_mb']:.2f} MB</code>",
        "• 핵심: 99기술 0토큰 전수 스윕 → 직각 X-Ray 1프레임 투시 (발끝 0.71m vs 적 3.28m · 빈틈 2.24m · 조기 +433ms)",
        f"• <b>{html.escape(notice)}</b>",
        "",
        html.escape(hashtags_line),
    ]
    caption = "\n".join(lines).strip()
    if len(caption) > 1000:
        caption = caption[:997] + "..."
    return caption


def build_multipart_form_data(
    fields: List[Tuple[str, str]],
    files: List[Tuple[str, str, str, bytes]],
) -> Tuple[bytes, str]:
    boundary = f"----BioForgeReelsBoundary{uuid.uuid4().hex}"
    chunks: List[bytes] = []
    for name, value in fields:
        chunks.append(f"--{boundary}\r\n".encode("utf-8"))
        chunks.append(f'Content-Disposition: form-data; name="{name}"\r\n\r\n'.encode("utf-8"))
        chunks.append(value.encode("utf-8"))
        chunks.append(b"\r\n")
    for field_name, filename, content_type, data in files:
        chunks.append(f"--{boundary}\r\n".encode("utf-8"))
        chunks.append(
            f'Content-Disposition: form-data; name="{field_name}"; filename="{filename}"\r\n'.encode("utf-8")
        )
        chunks.append(f"Content-Type: {content_type}\r\n\r\n".encode("utf-8"))
        chunks.append(data)
        chunks.append(b"\r\n")
    chunks.append(f"--{boundary}--\r\n".encode("utf-8"))
    return b"".join(chunks), f"multipart/form-data; boundary={boundary}"


def send_telegram_video_preview(
    storyboard: Dict[str, Any],
    mp4_path: Path,
    poster_jpg: Path,
    probe: Dict[str, Any],
    dry_run: bool,
) -> Optional[int]:
    if not mp4_path.is_file():
        raise FileNotFoundError(f"MP4 not found for Telegram preview: {mp4_path}")

    token, chat_id, cred_source = load_telegram_credentials_via_helper()
    caption = build_telegram_caption(storyboard, probe)

    if dry_run:
        print("=== [BIOFORGE REELS · TELEGRAM sendVideo DRY-RUN] ===")
        print("AUTO_UPLOAD      : False (LOCAL + CEO PHONE PREVIEW ONLY)")
        print(f"Video File       : {mp4_path} ({probe['file_bytes']:,} bytes / {probe['file_mb']:.2f} MB)")
        print(f"Poster Thumbnail : {poster_jpg} ({poster_jpg.stat().st_size if poster_jpg.is_file() else 0:,} bytes)")
        print(f"Dimensions       : {probe['width']}x{probe['height']} @ {probe['fps']}fps ({probe['duration_sec']}s)")
        print(f"Credentials Src  : {cred_source}")
        print(f"BOT_TOKEN Status : {'<CONFIGURED>' if token else '<MISSING>'}")
        print(f"CHAT_ID Status   : {'<CONFIGURED>' if chat_id else '<MISSING>'}")
        print("Form Fields      : width=1080, height=1920, supports_streaming=true, parse_mode=HTML")
        print("--- Caption Preview ---")
        print(caption)
        print("=== DRY-RUN COMPLETE (EXIT=0, ZERO SECRET LEAK) ===")
        return None

    if not token or not chat_id:
        raise RuntimeError(
            "TELEGRAM_BOT_TOKEN or TELEGRAM_CHAT_ID not configured in env or ~/.emped_telegram.env."
        )

    fields = [
        ("chat_id", chat_id),
        ("caption", caption),
        ("parse_mode", "HTML"),
        ("width", str(probe["width"])),
        ("height", str(probe["height"])),
        ("duration", str(int(round(probe["duration_sec"])))),
        ("supports_streaming", "true"),
    ]
    files = [
        ("video", mp4_path.name, "video/mp4", mp4_path.read_bytes()),
    ]
    if poster_jpg.is_file():
        files.append(("thumbnail", poster_jpg.name, "image/jpeg", poster_jpg.read_bytes()))

    body, content_type = build_multipart_form_data(fields, files)
    url = f"https://api.telegram.org/bot{token}/sendVideo"
    req = urllib.request.Request(
        url,
        data=body,
        headers={"Content-Type": content_type},
        method="POST",
    )

    def _scrub(msg: str) -> str:
        out = msg.replace(token, "<REDACTED_TOKEN>")
        if chat_id:
            out = out.replace(chat_id, "<REDACTED_CHAT_ID>")
        return out

    print(f"[TELEGRAM] Uploading {mp4_path.name} ({probe['file_mb']:.2f} MB) via sendVideo (source={cred_source})...")
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            raw = resp.read().decode("utf-8", errors="replace")
            data = json.loads(raw)
    except urllib.error.HTTPError as err:
        err_body = err.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"Telegram sendVideo HTTP {err.code}: {_scrub(err_body)}") from None
    except urllib.error.URLError as err:
        raise RuntimeError(f"Telegram sendVideo connection error: {_scrub(str(err.reason))}") from None

    if not data.get("ok"):
        raise RuntimeError(f"Telegram sendVideo API error: {_scrub(json.dumps(data, ensure_ascii=False))}")

    msg_id = data.get("result", {}).get("message_id")
    print(f"[TELEGRAM OK] Preview video delivered to CEO phone (message_id={msg_id}, auto_upload=false)")
    return int(msg_id) if msg_id is not None else None


def parse_args(argv: Optional[List[str]] = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="BioForge × HeroCraft Reusable 9:16 30s Reels/Shorts Factory (No Auto-Upload)",
    )
    parser.add_argument(
        "--storyboard",
        type=Path,
        default=DEFAULT_STORYBOARD,
        help=f"Storyboard JSON path (default: {DEFAULT_STORYBOARD})",
    )
    parser.add_argument(
        "--out",
        type=Path,
        default=DEFAULT_OUT_MP4,
        help=f"Output 9:16 MP4 path (default: {DEFAULT_OUT_MP4})",
    )
    parser.add_argument(
        "--poster",
        type=Path,
        default=None,
        help="Output poster JPG path (default: same path as --out with .jpg suffix)",
    )
    parser.add_argument(
        "--showcase-json",
        type=Path,
        default=DEFAULT_SHOWCASE_JSON,
        help=f"Showcase metadata JSON path (default: {DEFAULT_SHOWCASE_JSON})",
    )
    parser.add_argument(
        "--tmp-dir",
        type=Path,
        default=DEFAULT_TMP_DIR,
        help=f"Out-of-repo temporary build directory (default: {DEFAULT_TMP_DIR})",
    )
    parser.add_argument(
        "--send-telegram",
        action="store_true",
        help="Send rendered preview video directly to CEO phone via Telegram Bot API sendVideo.",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Preview pipeline / Telegram payload without external upload or destructive writes.",
    )
    parser.add_argument(
        "--force-render",
        action="store_true",
        help="Force re-rendering MP4 even when --send-telegram is used and MP4 already exists.",
    )
    return parser.parse_args(argv)


def main(argv: Optional[List[str]] = None) -> int:
    configure_utf8_console()
    args = parse_args(argv)
    print(
        "[DEPRECATED] tools/build_reels_mp4.py (v1 Pillow slideshow) is retired per CEO P0 (2026-12-06 16:38). "
        "Use tools/reels_studio/ (Remotion v2) + tools/send_delivery_report.py instead.",
        file=sys.stderr,
    )

    sb_path: Path = args.storyboard if args.storyboard.is_absolute() else (REPO_ROOT / args.storyboard)
    out_mp4: Path = args.out if args.out.is_absolute() else (REPO_ROOT / args.out)
    poster_jpg: Path = (
        args.poster
        if args.poster is not None
        else out_mp4.with_suffix(".jpg")
    )
    if not poster_jpg.is_absolute():
        poster_jpg = REPO_ROOT / poster_jpg
    showcase_json: Path = (
        args.showcase_json if args.showcase_json.is_absolute() else (REPO_ROOT / args.showcase_json)
    )
    tmp_dir: Path = args.tmp_dir

    if not sb_path.is_file():
        print(f"[ERROR] Storyboard not found: {sb_path}", file=sys.stderr)
        return 1

    storyboard = json.loads(sb_path.read_text(encoding="utf-8"))
    if storyboard.get("auto_upload", False):
        print("[ERROR] SAFETY BLOCK: auto_upload MUST be false. Refusing to proceed.", file=sys.stderr)
        return 1

    ffprobe_exe = resolve_tool(FFPROBE_CANDIDATES, "ffprobe")

    # Fast path when --send-telegram is invoked on an already-rendered MP4 (unless --force-render)
    need_render = True
    if args.send_telegram and out_mp4.is_file() and not args.force_render:
        need_render = False
    if args.dry_run and not args.send_telegram:
        print("=== [BIOFORGE REELS FACTORY · DRY-RUN] ===")
        print(f"Storyboard : {sb_path} ({len(storyboard['beats'])} beats)")
        print(f"Output MP4 : {out_mp4}")
        print(f"Poster JPG : {poster_jpg}")
        print(f"Tmp Dir    : {tmp_dir}")
        print("Auto-Upload: False (PERMANENTLY DISABLED)")
        return 0

    if need_render:
        uvx_exe = resolve_tool(UVX_CANDIDATES, "uvx")
        ffmpeg_exe = resolve_tool(FFMPEG_CANDIDATES, "ffmpeg")
        tmp_dir.mkdir(parents=True, exist_ok=True)

        fonts = FontBook()
        composer = ReelsComposer(storyboard, fonts)
        beat_timings, master_wav = generate_beat_tts(uvx_exe, ffmpeg_exe, ffprobe_exe, storyboard, tmp_dir)
        used_crf = encode_video_with_size_gate(
            ffmpeg_exe=ffmpeg_exe,
            composer=composer,
            storyboard=storyboard,
            beat_timings=beat_timings,
            master_wav=master_wav,
            out_mp4=out_mp4,
            poster_jpg=poster_jpg,
            tmp_dir=tmp_dir,
        )
        probe = probe_mp4_summary(ffprobe_exe, out_mp4)
        print(
            f"[FFPROBE] {probe['width']}x{probe['height']} @ {probe['fps']}fps | "
            f"v={probe['video_codec']}/{probe['pixel_format']} | a={probe['audio_codec']} | "
            f"dur={probe['duration_sec']}s | size={probe['file_bytes']:,} bytes ({probe['file_mb']:.2f} MB)"
        )
        write_showcase_json(
            showcase_path=showcase_json,
            storyboard=storyboard,
            out_mp4=out_mp4,
            poster_jpg=poster_jpg,
            probe=probe,
            beat_timings=beat_timings,
            used_crf=used_crf,
            telegram_sent=False,
        )
    else:
        probe = probe_mp4_summary(ffprobe_exe, out_mp4)

    if args.send_telegram:
        msg_id = send_telegram_video_preview(
            storyboard=storyboard,
            mp4_path=out_mp4,
            poster_jpg=poster_jpg,
            probe=probe,
            dry_run=args.dry_run,
        )
        if not args.dry_run:
            sent_at = dt.datetime.now(KST).isoformat(timespec="seconds")
            update_showcase_telegram_status(showcase_json, storyboard["id"], msg_id, sent_at)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
