# Custom Sky

A Ballest plugin for **360-degree custom skyboxes** (dome panoramas and cubemaps).

- Drop images into the plugin folder; every `.png` / `.jpg` / `.jpeg` is found automatically (no list file):
  - `skies\` — equirectangular **2:1** panorama (dome).
  - `cubemaps\` — **3x2 cubemap atlas** (row 0: +X -X +Y, row 1: -Y +Z -Z). Make one from 6 face images with
    `tools\make_cubemap_atlas.py` (in `source.zip`).
- Press **F8** or **F9** (or the **custom sky** main-menu/footer button) to open the window. **Prev Sky / Next Sky**
  cycles through all images in both folders (the window shows `[dome]` or `[cubemap]`), with on/off and dome size
  (**100% to 900%**, default **900%**).
- No cooking/rebuild needed for new images. Uses the host `Sky::` / `Plugins::ListFiles` APIs (included in the
  `version.dll` in this repo).

## Install

1. Close the game.
2. Copy `version.dll` from this repo into:
   `Ballest of Them All\Ballest\Binaries\Win64\version.dll`
   (host 0.42.5-live with the Sky / ListFiles APIs; keep a backup of your old `version.dll` if you want to go back).
3. Copy the `plugins\custom-sky` folder into:
   `Ballest of Them All\Ballest\Binaries\Win64\plugins\custom-sky\`
4. Start the game and load a track. The Custom Sky window opens once; **F8** or **F9** toggles it.

Everyone you play with needs this `version.dll` and the `custom-sky` folder.

## Adding your own sky

**Dome (equirectangular):** put a 360° 2:1 image (e.g. 4096x2048) PNG/JPG in `plugins\custom-sky\skies\`.

**Cubemap (6 faces):** pack your six faces (+X, -X, +Y, -Y, +Z, -Z) into a 3x2 atlas and put it in
`plugins\custom-sky\cubemaps\`:

```powershell
python tools\make_cubemap_atlas.py px.png nx.png py.png ny.png pz.png nz.png cubemaps\mysky.png --size 2048
```

`--size 2048` gives a 6144x4096 atlas (8K-cubemap equivalent). Templates are in `cubemaps\`.
Restart/reload the plugin and press Next Sky. No cooking needed.

## Source

`source.zip` contains the plugin source + UE 5.8 content project (to recook the materials with `cook.bat`) and the
host fork source/patch for the `Sky::` and `Plugins::ListFiles` APIs.
