# Custom Sky - creates the plugin's sky materials in /Game/Mods/custom_sky/:
#   M_Sky_Panorama: equirectangular 2:1 panorama dome (Unlit, Opaque, Two Sided; Panorama, Exposure, Tint)
#   M_Sky_Cubemap:  3x2 cubemap face atlas sampled by direction (same parameters)
# Run by cook.ps1 / cook.bat through UnrealEditor-Cmd -run=pythonscript.
import unreal

folder = "/Game/Mods/custom_sky"
lib = unreal.EditorAssetLibrary
mel = unreal.MaterialEditingLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()

if not lib.does_directory_exist(folder):
    lib.make_directory(folder)


def fresh_material(name):
    path = f"{folder}/{name}"
    if lib.does_asset_exist(path):
        lib.delete_asset(path)
    mat = tools.create_asset(name, folder, unreal.Material, unreal.MaterialFactoryNew())
    mat.set_editor_property("shading_model", unreal.MaterialShadingModel.MSM_UNLIT)
    mat.set_editor_property("blend_mode", unreal.BlendMode.BLEND_OPAQUE)
    mat.set_editor_property("two_sided", True)
    return mat


def panorama_texture(mat):
    tex = mel.create_material_expression(mat, unreal.MaterialExpressionTextureSampleParameter2D, -1200, 0)
    tex.set_editor_property("parameter_name", "Panorama")
    try:
        tex.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_COLOR)
    except Exception as e:
        unreal.log_warning(f"CustomSky: sampler_type not set: {e}")
    default_tex = unreal.load_asset("/Engine/EngineResources/WhiteSquareTexture")
    if default_tex:
        tex.set_editor_property("texture", default_tex)
    return tex


def brightness_and_emissive(mat, rgb_node, x=-400, y=0):
    exposure = mel.create_material_expression(mat, unreal.MaterialExpressionScalarParameter, x - 600, y + 250)
    exposure.set_editor_property("parameter_name", "Exposure")
    exposure.set_editor_property("default_value", 1.0)
    mul_e = mel.create_material_expression(mat, unreal.MaterialExpressionMultiply, x - 300, y + 100)
    mel.connect_material_expressions(rgb_node, "RGB", mul_e, "A")
    mel.connect_material_expressions(exposure, "", mul_e, "B")
    tint = mel.create_material_expression(mat, unreal.MaterialExpressionVectorParameter, x - 600, y + 450)
    tint.set_editor_property("parameter_name", "Tint")
    tint.set_editor_property("default_value", unreal.LinearColor(1.0, 1.0, 1.0, 1.0))
    mul_t = mel.create_material_expression(mat, unreal.MaterialExpressionMultiply, x, y + 200)
    mel.connect_material_expressions(mul_e, "", mul_t, "A")
    mel.connect_material_expressions(tint, "RGB", mul_t, "B")
    mel.connect_material_property(mul_t, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)


# --- M_Sky_Panorama (equirectangular dome) ----------------------------------------------------------------------------
mat = fresh_material("M_Sky_Panorama")
tex = panorama_texture(mat)
brightness_and_emissive(mat, tex)
mel.recompile_material(mat)
lib.save_asset(mat.get_path_name())
print("CUSTOM_SKY_ASSET_OK", mat.get_path_name())


# --- M_Sky_Cubemap (3x2 atlas: +X -X +Y / -Y +Z -Z) --------------------------------------------------------------------
mat = fresh_material("M_Sky_Cubemap")
tex = panorama_texture(mat)

counter = [0]


def mk(cls, **props):
    counter[0] += 1
    x = -2400 + (counter[0] % 12) * 160
    y = -900 + (counter[0] // 12) * 140
    n = mel.create_material_expression(mat, cls, x, y)
    for k, v in props.items():
        n.set_editor_property(k, v)
    return n


def cval(v):
    return mk(unreal.MaterialExpressionConstant, r=float(v))


def N(v, out=""):
    # Accept a node, or a (node, output) tuple.
    if isinstance(v, tuple):
        return v[0], (v[1] if len(v) > 1 else "")
    return v, out


def op(cls, a, ao=None, b=None, bo=None):
    a, ao = N(a, "" if ao is None else ao)
    b, bo = N(b, "" if bo is None else bo)
    n = mk(cls)
    mel.connect_material_expressions(a, ao, n, "A")
    mel.connect_material_expressions(b, bo, n, "B")
    return n, ""


def add(*args): return op(unreal.MaterialExpressionAdd, *args)
def sub(*args): return op(unreal.MaterialExpressionSubtract, *args)
def mul(*args): return op(unreal.MaterialExpressionMultiply, *args)
def div(*args): return op(unreal.MaterialExpressionDivide, *args)
def vmax(*args): return op(unreal.MaterialExpressionMax, *args)


def step(edge, eo, val, vo):
    n = mk(unreal.MaterialExpressionStep)
    mel.connect_material_expressions(edge, eo, n, "Y")
    mel.connect_material_expressions(val, vo, n, "X")
    return n, ""


def absval(a, ao):
    zero = cval(0)
    neg = sub(zero, "", a, ao)
    return vmax(a, ao, *neg)


def dcomp(vec, vec_out, r, g, b, name):
    basis = mk(unreal.MaterialExpressionConstant3Vector, constant=unreal.LinearColor(r, g, b, 1.0))
    n = mk(unreal.MaterialExpressionDotProduct)
    mel.connect_material_expressions(vec, vec_out, n, "A")
    mel.connect_material_expressions(basis, "", n, "B")
    return n, ""


def madd(base, coef, a, ao):
    c = cval(coef)
    p = mul(c, "", a, ao)
    n = add(cval(base), "", p[0], p[1])
    return n, ""


lp = mk(unreal.MaterialExpressionLocalPosition)
x = dcomp(lp, "XYZ", 1.0, 0.0, 0.0, "x")
y = dcomp(lp, "XYZ", 0.0, 1.0, 0.0, "y")
z = dcomp(lp, "XYZ", 0.0, 0.0, 1.0, "z")
ax = absval(*x)
ay = absval(*y)
az = absval(*z)

eps = cval(1e-5)
mx0 = vmax(*ax, eps, "")
my0 = vmax(*ay, eps, "")
mz0 = vmax(*az, eps, "")
one = cval(1.0)
ix = div(one, "", *mx0)
iy = div(one, "", *my0)
iz = div(one, "", *mz0)

# Largest axis masks (1 where that axis is selected).
sx_ge = step(*ay, *ax)      # ax >= ay
sx_ge2 = step(*az, *ax)     # ax >= az
mx = mul(*sx_ge, *sx_ge2)
one_minus_mx = sub(one, "", *mx)
sy_ge = step(*az, *ay)      # ay >= az
my = mul(*one_minus_mx, *sy_ge)
mz = sub(one, "", *add(*mx, *my))

# Sign masks.
px = step(cval(0), "", *x)
py = step(cval(0), "", *y)
pz = step(cval(0), "", *z)
nx = sub(one, "", *px)
ny = sub(one, "", *py)
nz = sub(one, "", *pz)

w = [
    mul(*mx, *px),   # +X
    mul(*mx, *nx),   # -X
    mul(*my, *py),   # +Y
    mul(*my, *ny),   # -Y
    mul(*mz, *pz),   # +Z
    mul(*mz, *nz),   # -Z
]

# Signed face-plane ratios.
xz_x = mul(*z, *ix)
xy_x = mul(*y, *ix)
x_y = mul(*x, *iy)
z_y = mul(*z, *iy)
x_z = mul(*x, *iz)
y_z = mul(*y, *iz)

# Cube face UVs (OpenGL cube map convention; image v=0 is top).
uf = [
    madd(0.5, -0.5, *xz_x),
    madd(0.5, 0.5, *xz_x),
    madd(0.5, 0.5, *x_y),
    madd(0.5, 0.5, *x_y),
    madd(0.5, 0.5, *x_z),
    madd(0.5, -0.5, *x_z),
]
vf = [
    madd(0.5, -0.5, *xy_x),
    madd(0.5, -0.5, *xy_x),
    madd(0.5, 0.5, *z_y),
    madd(0.5, -0.5, *z_y),
    madd(0.5, -0.5, *y_z),
    madd(0.5, -0.5, *y_z),
]
cols = [0.0, 1.0, 2.0, 0.0, 1.0, 2.0]
rows = [0.0, 0.0, 0.0, 1.0, 1.0, 1.0]
three = cval(3.0)
two = cval(2.0)
u_sum = None
v_sum = None
for i in range(6):
    u_tile = div(*add(*uf[i], cval(cols[i]), ""), three, "")
    v_tile = div(*add(*vf[i], cval(rows[i]), ""), two, "")
    u_part = mul(*w[i], *u_tile)
    v_part = mul(*w[i], *v_tile)
    u_sum = u_part if u_sum is None else add(*u_sum, *u_part)
    v_sum = v_part if v_sum is None else add(*v_sum, *v_part)

uv = mk(unreal.MaterialExpressionAppendVector)
mel.connect_material_expressions(u_sum[0], u_sum[1], uv, "A")
mel.connect_material_expressions(v_sum[0], v_sum[1], uv, "B")
mel.connect_material_expressions(uv, "", tex, "UVs")

brightness_and_emissive(mat, tex, x=-200, y=0)
mel.recompile_material(mat)
lib.save_asset(mat.get_path_name())
print("CUSTOM_SKY_ASSET_OK", mat.get_path_name())
