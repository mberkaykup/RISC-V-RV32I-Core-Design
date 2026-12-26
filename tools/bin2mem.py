#!/usr/bin/env python3
"""bin2mem.py - raw little-endian binary -> $readmemh file (one 32-bit word per line).

Usage: bin2mem.py input.bin output.mem [depth_words]
The image is zero-padded to depth_words (default 4096 = 16 KiB) so that
$readmemh fills the whole memory (Vivado and simulators stop warning).
"""
import sys


def main():
    if len(sys.argv) not in (3, 4):
        sys.exit(__doc__)
    depth = int(sys.argv[3]) if len(sys.argv) == 4 else 4096
    data = open(sys.argv[1], "rb").read()
    data += b"\x00" * (-len(data) % 4)
    if len(data) > depth * 4:
        sys.exit(f"error: image is {len(data)} bytes, memory holds {depth * 4}")
    data += b"\x00" * (depth * 4 - len(data))
    with open(sys.argv[2], "w") as f:
        for i in range(0, len(data), 4):
            word = int.from_bytes(data[i:i + 4], "little")
            f.write(f"{word:08x}\n")


if __name__ == "__main__":
    main()
