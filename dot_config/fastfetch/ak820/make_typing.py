"""Genera un GIF 128x128 del logo de fastfetch 'escribiendo código'."""
import sys
from PIL import Image, ImageDraw

SRC, OUT = sys.argv[1], sys.argv[2]
N = 128
logo = Image.open(SRC).convert("RGBA")          # 506x506, trazo engrosado
S = N / logo.width

# --- variantes en alta resolución -------------------------------------------
def erase(img, box):
    img.paste((0, 0, 0, 0), box)

base = logo.copy()
erase(base, (165, 305, 245, 358))                # quitar "</>"

LEFT_HAND = (50, 318, 104, 384)
RIGHT_HAND = (308, 318, 368, 384)
LIFT = 7

def lifted(img, box):
    out = img.copy()
    part = img.crop(box)
    erase(out, box)
    out.alpha_composite(part, (box[0], box[1] - LIFT))
    return out

def small(img):
    bg = Image.new("RGBA", img.size, (0, 0, 0, 255))
    bg.alpha_composite(img)
    return bg.resize((N, N), Image.LANCZOS).convert("RGB")

poses = [small(base), small(lifted(base, LEFT_HAND)), small(lifted(base, RIGHT_HAND))]

# --- código en la pantalla (coordenadas finales 128px) -----------------------
SX0, SY0 = 31, 78                                # esquina interior de la pantalla
PINK, BLUE, GREEN, YELLOW, GREY = (243, 139, 168), (137, 180, 250), (166, 227, 161), (249, 226, 175), (150, 150, 170)
LINES = [                                        # (sangría, [(largo, color), ...])
    (0, [(6, PINK), (9, BLUE), (4, GREY)]),
    (4, [(5, YELLOW), (12, GREEN)]),
    (4, [(7, PINK), (6, BLUE), (8, GREEN)]),
    (0, [(3, GREY)]),
]
LINE_GAP = 4
CHARS_PER_FRAME = 3

def draw_code(img, typed, cursor_on):
    d = ImageDraw.Draw(img)
    left = typed
    cx, cy = SX0, SY0
    for row, (indent, tokens) in enumerate(LINES):
        y = SY0 + row * LINE_GAP
        x = SX0 + indent
        for length, color in tokens:
            n = min(length, left)
            if n > 0:
                d.rectangle((x, y, x + n - 1, y + 1), fill=color)
            left -= n
            x += length + 2
            if left <= 0:
                cx, cy = x - (length - n) - 2 + 1, y
                break
        if left <= 0:
            break
        cx, cy = SX0, y + LINE_GAP
    if cursor_on:
        d.rectangle((cx, cy - 1, cx, cy + 2), fill=(255, 255, 255))

total = sum(sum(l for l, _ in t) for _, t in LINES)

# --- burbuja en el vaso -------------------------------------------------------
GLASS_X, GLASS_BOTTOM, GLASS_TOP = 109, 96, 82

frames, delays = [], []
typing_frames = -(-total // CHARS_PER_FRAME)
hold_frames = 8
for f in range(typing_frames + hold_frames):
    typing = f < typing_frames
    pose = poses[1 + f % 2] if typing else poses[0]
    img = pose.copy()
    draw_code(img, min(total, (f + 1) * CHARS_PER_FRAME), cursor_on=typing or (f // 2) % 2 == 0)
    by = GLASS_BOTTOM - (f * 14 // (typing_frames + hold_frames))
    ImageDraw.Draw(img).ellipse((GLASS_X, by, GLASS_X + 2, by + 2), outline=(240, 170, 120))
    frames.append(img)
    delays.append(110)

frames[0].save(OUT, save_all=True, append_images=frames[1:], duration=delays, loop=0)
print(f"{len(frames)} frames -> {OUT}")
