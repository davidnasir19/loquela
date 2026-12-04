#!/usr/bin/env python3
"""Génère l'icône Loquela (1024x1024) sans dépendance : fond nuit,
blobs dégradés cyan/indigo/rose et goutte de voix blanche centrale."""
import zlib, struct, math, os

SIZE = 1024

def lerp(a, b, t): return a + (b - a) * t

def smooth(t): return t * t * (3 - 2 * t)

# Couleurs : fond nuit, accents
NIGHT = (0.05, 0.06, 0.12)
CYAN = (0.36, 0.78, 1.00)
INDIGO = (0.55, 0.45, 1.00)
ROSE = (1.00, 0.42, 0.75)
WHITE = (1.0, 1.0, 1.0)

def blob(cx, cy, rx, ry, color, strength):
    def f(x, y):
        d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
        if d >= 1: return 0.0
        return strength * (1 - smooth(d)) ** 1.5
    return f

def inside_voice_blob(x, y, t):
    # Goutte centrée (0.5, 0.47), rayon ~0.30, contour harmonique
    cx, cy = 0.5 * SIZE, 0.47 * SIZE
    dx, dy = x - cx, y - cy
    ang = math.atan2(dy, dx)
    r = math.hypot(dx, dy)
    wobble = (math.sin(3 * ang + t * 0.7) * 0.05
              + math.sin(5 * ang - t * 0.5) * 0.03)
    target = 0.30 * SIZE * (1 + wobble)
    return r < target

rows = []
for y in range(SIZE):
    row = bytearray()
    row.append(0)  # filtre
    ty = y / SIZE
    for x in range(SIZE):
        tx = x / SIZE
        r, g, b = NIGHT
        for fx, fy, rad, color, strength in [
            (0.28 * SIZE, 0.26 * SIZE, 0.55 * SIZE, CYAN, 0.85),
            (0.78 * SIZE, 0.48 * SIZE, 0.60 * SIZE, INDIGO, 0.85),
            (0.42 * SIZE, 0.82 * SIZE, 0.50 * SIZE, ROSE, 0.70),
        ]:
            d = ((x - fx) / rad) ** 2 + ((y - fy) / rad) ** 2
            if d < 1:
                a = strength * (1 - smooth(d)) ** 1.5
                r = lerp(r, color[0], a)
                g = lerp(g, color[1], a)
                b = lerp(b, color[2], a)
        if inside_voice_blob(x, y, 1.0):
            # dégradé blanc → cyan clair dans la goutte
            t = smooth(min(1, math.hypot(x - 0.5 * SIZE, y - 0.47 * SIZE) / (0.30 * SIZE)))
            r = lerp(WHITE[0], CYAN[0], t * 0.7)
            g = lerp(WHITE[1], CYAN[1], t * 0.7)
            b = lerp(WHITE[2], CYAN[2], t * 0.7)
            # barres d'onde : 5 capsules sombres séparées, hauteurs variées
            bx = (x - 0.5 * SIZE) / (0.30 * SIZE)
            by = (y - 0.47 * SIZE) / (0.30 * SIZE)
            if abs(bx) < 0.5:
                centers = [-0.36, -0.18, 0.0, 0.18, 0.36]
                heights = [0.20, 0.34, 0.46, 0.34, 0.20]
                width = 0.055
                idx = min(4, max(0, int(round((bx + 0.36) / 0.18))))
                dx_bar = abs(bx - centers[idx])
                if dx_bar < width and abs(by) < heights[idx]:
                    r, g, b = 0.05, 0.06, 0.12
        row += bytes((int(r * 255), int(g * 255), int(b * 255)))
    rows.append(bytes(row))

raw = b"".join(rows)

def chunk(tag, data):
    c = tag + data
    return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xffffffff)

png = b"\x89PNG\r\n\x1a\n"
png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
png += chunk(b"IDAT", zlib.compress(raw, 9))
png += chunk(b"IEND", b"")

out = os.path.join(os.path.dirname(__file__), "..", "Design", "AppIcon1024.png")
os.makedirs(os.path.dirname(out), exist_ok=True)
with open(out, "wb") as fh:
    fh.write(png)
print("Icône écrite:", os.path.abspath(out), len(png), "octets")
