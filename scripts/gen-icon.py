#!/usr/bin/env python3
"""Generate the GGDD Extractor app icon.

Design:
  - 1024x1024 canvas (Apple's required @1x size for source assets)
  - Rounded square mask (macOS Sonoma+ style, ~22% corner radius)
  - Diagonal purple→blue gradient background
  - Centered white rounded square "card" (representing the encrypted config)
  - A bright key glyph on top (representing decryption)
  - Subtle shadow + highlight for depth
  - All glyphs hand-drawn with simple paths (no font dependency)
"""
from PIL import Image, ImageDraw, ImageFilter
import math

SIZE = 1024
CORNER_RADIUS = 224  # ~22% per Apple HIG

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))

def make_gradient(w, h, c1, c2, angle_deg=135):
    """Diagonal linear gradient."""
    img = Image.new("RGB", (w, h), c1)
    px = img.load()
    angle = math.radians(angle_deg)
    dx, dy = math.cos(angle), math.sin(angle)
    for y in range(h):
        for x in range(w):
            t = (x * dx + y * dy) / (w * abs(dx) + h * abs(dy))
            t = max(0.0, min(1.0, t))
            px[x, y] = lerp(c1, c2, t)
    return img

def rounded_mask(size, radius):
    """Alpha mask: white inside rounded rect, transparent outside."""
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle((0, 0, size - 1, size - 1), radius=radius, fill=255)
    return m

def draw_key(draw, cx, cy, scale, color):
    """Draw a stylized key glyph centered at (cx, cy)."""
    s = scale
    # Key bow (circular head) - left side
    bow_r = int(s * 0.22)
    bow_cx = cx - int(s * 0.18)
    bow_cy = cy
    # Bow outer ring
    draw.ellipse(
        [bow_cx - bow_r, bow_cy - bow_r, bow_cx + bow_r, bow_cy + bow_r],
        outline=color, width=int(s * 0.07)
    )
    # Bow inner hole
    inner_r = int(bow_r * 0.45)
    draw.ellipse(
        [bow_cx - inner_r, bow_cy - inner_r, bow_cx + inner_r, bow_cy + inner_r],
        fill=color
    )
    # Shaft - horizontal bar to the right
    shaft_y0 = cy - int(s * 0.05)
    shaft_y1 = cy + int(s * 0.05)
    shaft_x0 = bow_cx + bow_r - int(s * 0.04)
    shaft_x1 = cx + int(s * 0.30)
    draw.rounded_rectangle(
        [shaft_x0, shaft_y0, shaft_x1, shaft_y1],
        radius=int(s * 0.05), fill=color
    )
    # Teeth at the right end (two notches going down)
    teeth_x = cx + int(s * 0.30)
    teeth_top = cy - int(s * 0.05)
    teeth_bot = cy + int(s * 0.05)
    # First tooth
    draw.rectangle(
        [teeth_x - int(s * 0.04), teeth_bot,
         teeth_x - int(s * 0.01), teeth_bot + int(s * 0.13)],
        fill=color
    )
    # Second tooth (further right)
    draw.rectangle(
        [teeth_x + int(s * 0.04), teeth_bot,
         teeth_x + int(s * 0.07), teeth_bot + int(s * 0.09)],
        fill=color
    )

def draw_sparkle(draw, cx, cy, r, color, alpha=180):
    """Small 4-point sparkle for accent."""
    pts = []
    for i in range(8):
        ang = i * math.pi / 4
        rad = r if i % 2 == 0 else r * 0.35
        pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
    draw.polygon(pts, fill=color)

def main():
    # 1) Background gradient (purple → blue, diagonal)
    bg = make_gradient(SIZE, SIZE, (110, 86, 207), (64, 156, 255), angle_deg=135)
    bg = bg.filter(ImageFilter.SMOOTH)

    # 2) Subtle radial highlight from top-left
    overlay = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    for r in range(SIZE // 2, 0, -10):
        a = int(50 * (1 - r / (SIZE // 2)))
        od.ellipse([SIZE//2 - r, SIZE//2 - r, SIZE//2 + r, SIZE//2 + r],
                   fill=(255, 255, 255, max(0, a)))
    bg = Image.alpha_composite(bg.convert("RGBA"), overlay)

    # 3) Draw the rounded-square mask & apply
    mask = rounded_mask(SIZE, CORNER_RADIUS)
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    canvas.paste(bg, (0, 0), mask)

    # 4) Draw the white "card" (representing the encrypted config)
    d = ImageDraw.Draw(canvas)
    card_pad = int(SIZE * 0.18)
    card_r = int(SIZE * 0.10)
    # Drop shadow for the card
    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle(
        [card_pad + 8, card_pad + 14, SIZE - card_pad + 8, SIZE - card_pad + 14],
        radius=card_r, fill=(0, 0, 0, 90)
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=18))
    canvas = Image.alpha_composite(canvas, shadow)
    d = ImageDraw.Draw(canvas)
    # Card itself - white with a slight gradient feel via two layers
    d.rounded_rectangle(
        [card_pad, card_pad, SIZE - card_pad, SIZE - card_pad],
        radius=card_r, fill=(255, 255, 255, 255)
    )
    # Subtle top highlight on card
    highlight = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    hd = ImageDraw.Draw(highlight)
    hd.rounded_rectangle(
        [card_pad, card_pad, SIZE - card_pad, card_pad + int(SIZE * 0.18)],
        radius=card_r, fill=(255, 255, 255, 200)
    )
    canvas = Image.alpha_composite(canvas, highlight)
    d = ImageDraw.Draw(canvas)

    # 5) Draw the key on top of the card
    # The key goes from upper-left to lower-right at ~25° angle
    key_scale = SIZE * 0.50
    # Rotate the key by drawing onto a temp image and rotating
    key_layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    kd = ImageDraw.Draw(key_layer)
    draw_key(kd, SIZE // 2, SIZE // 2, key_scale, (76, 52, 196, 255))
    key_layer = key_layer.rotate(-22, resample=Image.BICUBIC, center=(SIZE//2, SIZE//2))
    canvas = Image.alpha_composite(canvas, key_layer)
    d = ImageDraw.Draw(canvas)

    # 6) Sparkles for accent (top-right + bottom-left of card)
    draw_sparkle(d, int(SIZE * 0.78), int(SIZE * 0.22), int(SIZE * 0.04), (255, 255, 255, 230))
    draw_sparkle(d, int(SIZE * 0.22), int(SIZE * 0.78), int(SIZE * 0.03), (255, 255, 255, 200))
    draw_sparkle(d, int(SIZE * 0.85), int(SIZE * 0.85), int(SIZE * 0.02), (255, 255, 255, 180))

    # 7) Add a subtle inner border for that "Apple-y" depth
    border = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    bd = ImageDraw.Draw(border)
    bd.rounded_rectangle(
        [1, 1, SIZE - 2, SIZE - 2],
        radius=CORNER_RADIUS, outline=(255, 255, 255, 60), width=2
    )
    canvas = Image.alpha_composite(canvas, border)

    # Save the 1024 master
    out = "/Users/edwin/ggdd-extractor-pkg/AppIcon.png"
    canvas.save(out, "PNG", optimize=True)
    print(f"✅ wrote {out}  ({SIZE}x{SIZE})")

if __name__ == "__main__":
    main()
