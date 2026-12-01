"""Turn a Radiance .hdr panorama into an 8-bit PNG (raylib 6.2 is built without HDR support).

    xtalk_py/.venv/bin/python -I tools/hdr_to_png.py IN.hdr OUT.png [WIDTH]

Reads the RGBE pixels (flat or run-length encoded scanlines), applies a simple exposure + Reinhard tone map and
the sRGB gamma, shrinks to WIDTH (default 1024, height = WIDTH / 2 for a panorama) and saves it with raylib.
Made for models_skybox_rendering (x1-16 round 3): raylib's dresden_square_2k.hdr is CC0 (Poly Haven).
"""
import sys
import numpy as np
from raylib import rl, ffi


def read_hdr(path):
    data = open(path, 'rb').read()
    pos = 0
    while True:                                     # header lines up to the blank one
        end = data.index(b'\n', pos)
        line = data[pos:end]
        pos = end + 1
        if line == b'':
            break
    end = data.index(b'\n', pos)
    dims = data[pos:end].split()                    # b'-Y' h b'+X' w
    pos = end + 1
    h, w = int(dims[1]), int(dims[3])
    out = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        if w >= 8 and data[pos] == 2 and data[pos + 1] == 2 and (data[pos + 2] << 8 | data[pos + 3]) == w:
            pos += 4
            for c in range(4):                      # new-style RLE: each channel on its own
                x = 0
                while x < w:
                    n = data[pos]
                    pos += 1
                    if n > 128:
                        n -= 128
                        out[y, x:x + n, c] = data[pos]
                        pos += 1
                    else:
                        out[y, x:x + n, c] = np.frombuffer(data, np.uint8, n, pos)
                        pos += n
                    x += n
        else:
            out[y] = np.frombuffer(data, np.uint8, w * 4, pos).reshape(w, 4)
            pos += w * 4
    e = out[..., 3].astype(np.int32)
    scale = np.where(e > 0, np.ldexp(1.0, e - 136), 0.0)
    return out[..., :3].astype(np.float64) * scale[..., None]


def main():
    src, dst = sys.argv[1], sys.argv[2]
    width = int(sys.argv[3]) if len(sys.argv) > 3 else 1024
    rgb = read_hdr(src)
    h, w, _ = rgb.shape
    step = max(1, w // width)
    rgb = rgb[:h - h % step, :w - w % step].reshape(h // step, step, w // step, step, 3).mean(axis=(1, 3))
    rgb = rgb / (1.0 + rgb)                         # Reinhard
    rgb = np.clip(rgb, 0, 1) ** (1 / 2.2)
    px = np.ascontiguousarray((rgb * 255 + 0.5).astype(np.uint8))
    img = ffi.new('Image *')
    buf = ffi.from_buffer(px)
    img.data = buf
    img.width, img.height, img.mipmaps, img.format = px.shape[1], px.shape[0], 1, 4   # R8G8B8
    rl.ExportImage(img[0], dst.encode())
    print('wrote', dst, px.shape[1], 'x', px.shape[0])


main()
