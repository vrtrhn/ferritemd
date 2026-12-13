#!/usr/bin/env python3
"""Generate a crisp, minimal native macOS AppIcon.icns using pure Python + macOS iconutil."""
import math
import pathlib
import shutil
import struct
import subprocess
import tempfile
import zlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "AppIcon.icns"


def write_png(path: pathlib.Path, size: int, rgba: bytes) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = bytearray()
    stride = size * 4
    for y in range(size):
        raw.append(0)
        raw.extend(rgba[y * stride : (y + 1) * stride])

    ihdr = struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def render_icon(size: int) -> bytes:
    buf = bytearray(size * size * 4)
    pad = size * 0.09
    rad = size * 0.22
    x0, y0, x1, y1 = pad, pad, size - pad, size - pad

    for y in range(size):
        ny = y / size
        for x in range(size):
            nx = x / size
            # Signed distance to rounded macOS squircle-like rect
            dx = max(x0 + rad - x, 0.0, x - (x1 - rad))
            dy = max(y0 + rad - y, 0.0, y - (y1 - rad))
            dist = math.hypot(dx, dy) - rad
            if dist > 1.0:
                continue
            alpha = 1.0 if dist < -0.5 else max(0.0, min(1.0, 0.5 - dist))

            # Subtle dark obsidian gradient with blue rim glow
            r = int(22 + 16 * (1.0 - ny))
            g = int(24 + 20 * (1.0 - ny))
            b = int(32 + 30 * (1.0 - ny))

            # Crisp inner border highlight
            if -size * 0.022 < dist < -0.2:
                r = min(255, r + 34)
                g = min(255, g + 48)
                b = min(255, b + 74)

            # Geometric "M" + accent arrow glyph in center
            gx = (nx - 0.5) / 0.30
            gy = (ny - 0.5) / 0.24
            on_m = False
            on_accent = False
            if -1.0 <= gx <= 1.0 and -1.0 <= gy <= 1.0:
                # Left stem of M
                if -1.0 <= gx <= -0.68:
                    on_m = True
                # Middle-right stem of M
                elif 0.14 <= gx <= 0.44:
                    on_m = True
                # Left diagonal of M
                elif -0.78 <= gx <= -0.18 and abs((gy + 0.85) - (gx + 0.84) * 1.9) < 0.24:
                    on_m = True
                # Right diagonal of M
                elif -0.28 <= gx <= 0.26 and abs((gy + 0.85) - (0.30 - gx) * 1.9) < 0.24:
                    on_m = True
                # Blue down-arrow on right (Markdown symbol)
                if 0.68 <= gx <= 0.96 and -0.92 <= gy <= 0.35:
                    on_accent = True
                if 0.46 <= gx <= 1.18 and 0.15 <= gy <= 0.96:
                    if abs(gx - 0.82) <= (0.96 - gy) * 0.52:
                        on_accent = True

            if on_accent:
                r, g, b = 41, 151, 255  # Apple blue accent
            elif on_m:
                r, g, b = 245, 246, 250

            idx = (y * size + x) * 4
            buf[idx] = r
            buf[idx + 1] = g
            buf[idx + 2] = b
            buf[idx + 3] = int(alpha * 255)
    return bytes(buf)


def main() -> None:
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        iconset = pathlib.Path(tmp) / "AppIcon.iconset"
        iconset.mkdir()
        specs = [
            ("icon_16x16.png", 16),
            ("icon_16x16@2x.png", 32),
            ("icon_32x32.png", 32),
            ("icon_32x32@2x.png", 64),
            ("icon_128x128.png", 128),
            ("icon_128x128@2x.png", 256),
            ("icon_256x256.png", 256),
            ("icon_256x256@2x.png", 512),
        ]
        cache = {}
        for name, sz in specs:
            if sz not in cache:
                cache[sz] = render_icon(sz)
            write_png(iconset / name, sz, cache[sz])
        subprocess.check_call(["iconutil", "-c", "icns", str(iconset), "-o", str(OUT)])
    print(f"Generated {OUT} ({OUT.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
