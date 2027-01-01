"""Pack six cubemap face images into the 3x2 atlas used by M_Sky_Cubemap.

    python tools/make_cubemap_atlas.py px nx py ny pz nz cubemaps\\mysky.png [--size 2048]

Face order: +X, -X, +Y, -Y, +Z, -Z.  Atlas layout:
    row 0:  +X   -X   +Y
    row 1:  -Y   +Z   -Z
Each face is resized to size x size (default 2048; output PNG/JPG, 3*size x 2*size).
Faces follow the OpenGL cube map convention used by M_Sky_Cubemap.
"""
import argparse
import os
import sys

try:
    from PIL import Image
except ImportError:
    sys.exit("Pillow is needed: pip install pillow")


def main():
    ap = argparse.ArgumentParser(description="Pack six cubemap faces into a 3x2 atlas PNG/JPG.")
    ap.add_argument("faces", nargs=6, help="px nx py ny pz nz image files, in that order (+X -X +Y -Y +Z -Z)")
    ap.add_argument("output", help="output image (png or jpg), e.g. cubemaps/mysky.png")
    ap.add_argument("--size", type=int, default=2048, help="pixels per face (default 2048)")
    a = ap.parse_args()
    size = max(64, a.size)
    atlas = Image.new("RGB", (size * 3, size * 2))
    for i, path in enumerate(a.faces):
        if not os.path.isfile(path):
            sys.exit(f"missing face image: {path}")
        im = Image.open(path).convert("RGB").resize((size, size), Image.LANCZOS)
        col, row = i % 3, i // 3
        atlas.paste(im, (col * size, row * size))
    out_dir = os.path.dirname(os.path.abspath(a.output))
    os.makedirs(out_dir, exist_ok=True)
    ext = os.path.splitext(a.output)[1].lower()
    if ext in (".jpg", ".jpeg"):
        atlas.save(a.output, quality=92)
    else:
        atlas.save(a.output, optimize=True)
    print(f"wrote {a.output} ({atlas.size[0]}x{atlas.size[1]})")


if __name__ == "__main__":
    main()
