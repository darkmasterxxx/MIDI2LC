#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Draws the MIDI2LC app icon (three faders on a dark tile) as a 1024x1024 PNG using only the standard library.
import struct, sys, zlib
N = 1024
out = sys.argv[1] if len(sys.argv) > 1 else "icon-1024.png"
BG, TRACK, KNOB = (34, 34, 38), (90, 90, 98), (255, 170, 40)

def in_round_rect(x, y, x0, y0, x1, y1, r):
    if x < x0 or x > x1 or y < y0 or y > y1: return False
    cx = min(max(x, x0 + r), x1 - r); cy = min(max(y, y0 + r), y1 - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r

faders = [(0.28, 0.55), (0.50, 0.35), (0.72, 0.62)]
rows = []
for y in range(N):
    row = bytearray([0])
    for x in range(N):
        px = (0, 0, 0, 0)
        if in_round_rect(x, y, N * .05, N * .05, N * .95, N * .95, N * .22):
            px = BG + (255,)
            for fx, fy in faders:
                if in_round_rect(x, y, N * (fx - .02), N * .2, N * (fx + .02), N * .8, N * .02):
                    px = TRACK + (255,)
                if (x - N * fx) ** 2 + (y - N * fy) ** 2 <= (N * .07) ** 2:
                    px = KNOB + (255,)
        row += bytes(px)
    rows.append(bytes(row))
raw = b"".join(rows)

def chunk(t, d):
    c = struct.pack(">I", len(d)) + t + d
    return c + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 6, 0, 0, 0)) \
      + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
open(out, "wb").write(png)
