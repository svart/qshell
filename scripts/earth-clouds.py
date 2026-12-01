#!/usr/bin/env python3
"""Refresh the shared Earth cloud texture and report its cache timestamp."""
import os
from pathlib import Path
import struct
import sys
import tempfile
from urllib.request import Request, urlopen
import zlib


URL = "https://clouds.matteason.co.uk/images/2048x1024/clouds-alpha.png"
MAX_DOWNLOAD = 6 * 1024 * 1024
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"


def valid_texture(data):
    """Check dimensions, alpha channel, checksums and pixel stream before replacing the cache."""
    if not data.startswith(PNG_SIGNATURE):
        return False

    position = len(PNG_SIGNATURE)
    channels = 0
    compressed = bytearray()
    while position + 12 <= len(data):
        size, kind = struct.unpack_from(">I4s", data, position)
        end = position + size + 12
        if end > len(data):
            return False
        payload = data[position + 8:end - 4]
        if zlib.crc32(kind + payload) != struct.unpack_from(">I", data, end - 4)[0]:
            return False

        if position == len(PNG_SIGNATURE):
            if kind != b"IHDR" or size != 13:
                return False
            width, height, depth, color, compression, filters, interlace = struct.unpack(">IIBBBBB", payload)
            if (width, height, depth, compression, filters, interlace) != (2048, 1024, 8, 0, 0, 0):
                return False
            channels = {4: 2, 6: 4}.get(color, 0)
            if not channels:
                return False
        elif kind == b"IDAT":
            compressed.extend(payload)
        elif kind == b"IEND":
            if size or end != len(data):
                return False
            stride = 2048 * channels + 1
            expected = 1024 * stride
            decoder = zlib.decompressobj()
            try:
                pixels = decoder.decompress(compressed, expected + 1)
            except zlib.error:
                return False
            return (
                decoder.eof and not decoder.unused_data and len(pixels) == expected
                and all(row_filter <= 4 for row_filter in pixels[::stride])
            )
        elif kind[0] & 32 == 0:
            return False
        position = end

    return False


def report(path):
    print(path.stat().st_mtime_ns // 1_000_000, flush=True)


def refresh(path):
    file = None
    try:
        try:
            with path.open("rb") as cached:
                previous = cached.read(MAX_DOWNLOAD + 1)
            if len(previous) <= MAX_DOWNLOAD and valid_texture(previous):
                report(path)
        except FileNotFoundError:
            previous = b""

        request = Request(URL, headers={"User-Agent": "qshell-earth-wallpaper/1.0"})
        with urlopen(request, timeout=12) as response:
            data = response.read(MAX_DOWNLOAD + 1)
        if len(data) > MAX_DOWNLOAD or not valid_texture(data):
            raise ValueError("provider returned an invalid cloud texture")
        # A provider or CDN can serve the same frame repeatedly. Its age
        # counts from when it first entered the cache.
        if data == previous:
            return 0

        path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as pending:
            file = Path(pending.name)
            pending.write(data)
        os.replace(file, path)
        file = None
        report(path)
        return 0
    except (OSError, ValueError) as error:
        print(f"Earth clouds: {error}", file=sys.stderr)
        return 1
    finally:
        if file is not None:
            file.unlink(missing_ok=True)


if __name__ == "__main__":
    sys.exit(refresh(Path(sys.argv[1])))
