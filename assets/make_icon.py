"""Hairpin app icon: white hairpin-switchback road on Strava orange.

Draws at 4x and downsamples for clean antialiasing. The glyph spans ~70%
of the tile so it reads at thumbnail size (icon-glyph-must-fill-tile rule).
"""
from PIL import Image, ImageDraw
import math
import os

S = 4096
FINAL = 1024
ORANGE = (252, 82, 0, 255)
ORANGE_DEEP = (224, 66, 0, 255)
WHITE = (255, 255, 255, 255)

img = Image.new("RGBA", (S, S), ORANGE)
draw = ImageDraw.Draw(img)

# Subtle vertical gradient for depth (flat enough to stay minimal).
for y in range(S):
    t = y / S
    r = int(ORANGE[0] + (ORANGE_DEEP[0] - ORANGE[0]) * t)
    g = int(ORANGE[1] + (ORANGE_DEEP[1] - ORANGE[1]) * t)
    b = int(ORANGE[2] + (ORANGE_DEEP[2] - ORANGE[2]) * t)
    draw.line([(0, y), (S, y)], fill=(r, g, b, 255))


def sample_path(n=1200):
    """The hairpin: up the left leg, 180-degree turn, down the right leg."""
    left_x = S * 0.30
    right_x = S * 0.70
    bottom_y = S * 0.86
    turn_y = S * 0.33
    radius = (right_x - left_x) / 2
    cx = (left_x + right_x) / 2

    pts = []
    leg = int(n * 0.36)
    arc = n - 2 * leg
    for i in range(leg):
        t = i / (leg - 1)
        pts.append((left_x, bottom_y + (turn_y - bottom_y) * t))
    for i in range(arc):
        a = math.pi - math.pi * (i / (arc - 1))
        pts.append((cx + radius * math.cos(a), turn_y - radius * math.sin(a)))
    for i in range(leg):
        t = i / (leg - 1)
        pts.append((right_x, turn_y + (bottom_y - turn_y) * t))
    return pts


def stroke(points, width, color):
    r = width / 2
    for x, y in points:
        draw.ellipse([x - r, y - r, x + r, y + r], fill=color)


path = sample_path()

# Road bed in white.
stroke(path, S * 0.155, WHITE)

# Dashed center line in orange, drawn as gaps along the same path.
dash_on = 26
dash_off = 20
i = 0
seg = []
step = max(1, len(path) // 400)
compact = path[::step]
while i < len(compact):
    seg = compact[i:i + dash_on]
    stroke(seg, S * 0.030, ORANGE)
    i += dash_on + dash_off

out = img.resize((FINAL, FINAL), Image.LANCZOS).convert("RGB")
out_dir = os.path.dirname(os.path.abspath(__file__))
out.save(os.path.join(out_dir, "icon_1024.png"))
print("wrote icon_1024.png")
