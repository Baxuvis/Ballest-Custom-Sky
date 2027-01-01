"""Make models/sky_dome.glb: a UV sphere (radius 1, equirectangular UVs) for the sky material.

Run from anywhere:
    python tools/make_dome_glb.py

UV layout (standard equirectangular panorama, 2:1):
    u = longitude / 360  (0..1 around the horizon)
    v = latitude / 180   (0 at the zenith/top, 1 at the nadir/bottom; glTF UV origin is top-left)
The host scales the dome and positions it around the camera; the material is two-sided so it shows from inside.
"""
import json
import os
import struct

SEGMENTS = 64      # around the horizon
RINGS = 32         # pole to pole

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out_path = os.path.join(root, "models", "sky_dome.glb")
os.makedirs(os.path.dirname(out_path), exist_ok=True)

positions = []
normals = []
uvs = []
indices = []

for j in range(RINGS + 1):
    lat = (0.5 - j / RINGS) * 3.141592653589793      # +pi/2 at top .. -pi/2 at bottom
    clat = __import__("math").cos(lat)
    slat = __import__("math").sin(lat)
    for i in range(SEGMENTS + 1):
        lon = (i / SEGMENTS) * 6.283185307179586 - 3.141592653589793
        x = clat * __import__("math").cos(lon)
        y = clat * __import__("math").sin(lon)
        z = slat
        positions += [x, y, z]
        normals += [x, y, z]
        # u mirrored so the panorama reads correctly when viewed from inside the dome
        uvs += [1.0 - i / SEGMENTS, j / RINGS]

for j in range(RINGS):
    for i in range(SEGMENTS):
        a = j * (SEGMENTS + 1) + i
        b = a + 1
        c = a + (SEGMENTS + 1)
        d = c + 1
        # Outward winding; the two-sided unlit material also shows the inside.
        indices += [a, b, c, b, d, c]

pos_bytes = struct.pack("<%df" % len(positions), *positions)
nrm_bytes = struct.pack("<%df" % len(normals), *normals)
uv_bytes = struct.pack("<%df" % len(uvs), *uvs)
idx_bytes = struct.pack("<%dI" % len(indices), *indices)

def pad4(b, fill=b"\x00"):
    return b + fill * ((4 - len(b) % 4) % 4)

buf = b""
views = []
accessors = []

def add(data, target=None):
    global buf
    off = len(buf)
    buf = pad4(buf + data)
    views.append({"buffer": 0, "byteOffset": off, "byteLength": len(data), **({"target": target} if target else {})})
    return len(views) - 1

v_pos = add(pos_bytes, 34962)
v_nrm = add(nrm_bytes, 34962)
v_uv = add(uv_bytes, 34962)
v_idx = add(idx_bytes, 34963)

accessors.append({"bufferView": v_pos, "componentType": 5126, "count": len(positions) // 3, "type": "VEC3",
                  "min": [-1.0, -1.0, -1.0], "max": [1.0, 1.0, 1.0]})
accessors.append({"bufferView": v_nrm, "componentType": 5126, "count": len(normals) // 3, "type": "VEC3"})
accessors.append({"bufferView": v_uv, "componentType": 5126, "count": len(uvs) // 2, "type": "VEC2"})
accessors.append({"bufferView": v_idx, "componentType": 5125, "count": len(indices), "type": "SCALAR"})

gltf = {
    "asset": {"version": "2.0", "generator": "custom-sky make_dome_glb.py"},
    "scene": 0,
    "scenes": [{"nodes": [0]}],
    "nodes": [{"mesh": 0, "name": "SkyDome"}],
    "meshes": [{"name": "SkyDome", "primitives": [{
        "attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
        "indices": 3,
        "mode": 4,
    }]}],
    "buffers": [{"byteLength": len(buf)}],
    "bufferViews": views,
    "accessors": accessors,
}

json_chunk = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
json_chunk = pad4(json_chunk, b" ")            # glTF: JSON chunk padded with spaces
bin_chunk = pad4(buf)
total = 12 + 8 + len(json_chunk) + 8 + len(bin_chunk)

with open(out_path, "wb") as f:
    f.write(struct.pack("<4sII", b"glTF", 2, total))
    f.write(struct.pack("<I4s", len(json_chunk), b"JSON"))
    f.write(json_chunk)
    f.write(struct.pack("<I4s", len(bin_chunk), b"BIN\x00"))
    f.write(bin_chunk)

print(f"wrote {out_path} ({os.path.getsize(out_path)} bytes, {len(positions)//3} vertices, {len(indices)//3} triangles)")
