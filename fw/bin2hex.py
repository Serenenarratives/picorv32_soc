#!/usr/bin/env python3
import struct
import sys

with open(sys.argv[1], "rb") as f:
    data = f.read()

pad = (4 - (len(data) % 4)) % 4
data += b"\x00" * pad

for i in range(0, len(data), 4):
    word = struct.unpack("<I", data[i : i + 4])[0]
    print(f"{word:08X}")
