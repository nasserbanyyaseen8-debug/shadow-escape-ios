import math
import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "app_icon.png")
os.makedirs(os.path.dirname(OUT), exist_ok=True)

W = H = 1024
rows = []
for y in range(H):
    row = bytearray([0])
    ny = (y - H / 2) / (H / 2)
    for x in range(W):
        nx = (x - W / 2) / (W / 2)
        d = math.sqrt(nx * nx + ny * ny)
        glow = max(0.0, 1.0 - d)
        r = int(8 + 18 * glow)
        g = int(14 + 42 * glow)
        b = int(34 + 80 * glow)
        diamond = abs(nx) + abs(ny)
        if diamond < 0.52:
            t = 1.0 - diamond / 0.52
            r = int(20 + 70 * t)
            g = int(150 + 90 * t)
            b = int(210 + 45 * t)
            if abs(nx) < 0.055 and ny > -0.32 and ny < 0.34:
                r, g, b = 235, 250, 255
        elif 0.52 <= diamond < 0.58:
            r, g, b = 90, 220, 255
        row.extend((max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)), 255))
    rows.append(bytes(row))

raw = b"".join(rows)


def chunk(tag, data):
    c = struct.pack(">I", len(data)) + tag + data
    return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


png = b"\x89PNG\r\n\x1a\n"
png += chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 6, 0, 0, 0))
png += chunk(b"IDAT", zlib.compress(raw, 9))
png += chunk(b"IEND", b"")
with open(OUT, "wb") as f:
    f.write(png)
print("ICON_OK", OUT, len(png))
