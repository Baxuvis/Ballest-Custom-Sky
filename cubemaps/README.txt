Put cubemap sky atlases here: PNG or JPG, 3x2 grid of the six cube faces:
  row 0: +X  -X  +Y
  row 1: -Y  +Z  -Z

Templates: cubemap-template.png (3072x2048, 1024/face) and cubemap-template-8k.png (6144x4096, 2048/face).

Pack six face images (+X -X +Y -Y +Z -Z):
  python tools\make_cubemap_atlas.py px.png nx.png py.png ny.png pz.png nz.png cubemaps\mysky.png --size 2048

--size is pixels per face (default 2048 = 6144x4096 atlas, 8K-cubemap equivalent; 4096 = 12288x8192).

Every .png / .jpg / .jpeg file in this folder is found automatically by the plugin as [cubemap].
Images in the "skies" folder are equirectangular (2:1) [dome] images. No cook/rebuild needed for new images.
