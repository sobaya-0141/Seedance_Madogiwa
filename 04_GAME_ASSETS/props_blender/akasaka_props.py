"""赤坂ステージ（ステージ4「赤坂 大逃走」）の大道具。

- 一ツ木通りの雑居ビル4種（6〜8階建て・幅6m）: 麻布十番の店（azabu_shops.py）より背が高く細長い。
  1階の店先・窓・外壁の部品は azabu_shops.py の Kit をそのまま借り、各階の袖看板（文字と色）はゲーム側で付ける
- サカス前広場: キッチンカー（ゴール）、冬のイルミネーションの木（金・青）
- 殴ると飛ぶ小物: 分別ゴミ箱、電飾スタンド看板（文字はゲーム側）、針葉樹の鉢植え

正面は -Y、上は +Z、足元の中心が原点（建物は外壁の正面が y = 0、奥行きは +Y 方向に 4m。azabu_shops.py と同じ約束）。
blender --background --python akasaka_props.py -- --out ../models3d/blender/akasaka [--only zakkyo_a,kitchen_car] [--no-preview]
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
from mathutils import Vector  # noqa: E402

import propkit as k  # noqa: E402

OUT = k.out_dir()
PREVIEW = "--no-preview" not in sys.argv
ONLY = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else []

# azabu_shops.py の部品（Kit・THEMES など）を借りる。読み込むと末尾で全部の店を作り直してしまうので、
# 読み込む間だけ「--only <どれにも当たらない名前>」を付けて、何も作らせない
_argv = sys.argv[:]
sys.argv = [a for a in sys.argv if a not in ONLY and a != "--only"] + ["--only", "__none__"]
import azabu_shops as shops  # noqa: E402
sys.argv = _argv
shops.TEX_OUT = os.path.join(OUT, "textures")   # 部屋・店内の絵は赤坂のフォルダに書く

REGISTRY = []


def fit(fn):
    REGISTRY.append(fn)
    return fn


def rod(name, a, b, r, material, verts=8, r2=None):
    """点 a から点 b へ伸びる円柱（枝など）"""
    a, b = Vector(a), Vector(b)
    d = b - a
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_euler()
    return k.cyl(name, r, d.length, tuple((a + b) / 2), material, verts=verts, rot=tuple(rot), r2=r2)


# ---------------------------------------------------------------- 一ツ木通りの雑居ビル

def _sign_frame(kit, W, H, side=1):
    """袖看板を取り付ける鉄骨の枠（建物の端・2階から屋上まで）。看板の板はゲーム側で各階に付ける"""
    x = side * (W / 2 - 0.45)
    for dy in (-0.55, -1.15):
        k.box("signframe_post", (0.08, 0.08, H - 2.6), (x, dy, 2.9 + (H - 2.6) / 2), kit.iron, bevel=0.005)
    for z in range(3, int(H), 3):
        k.box("signframe_arm", (0.06, 1.2, 0.06), (x, -0.6, z), kit.iron, bevel=0.0)


def _upper_windows(kit, W, floors, lit_ratio=0.7, rail=False, cols=2, wide=1.6):
    for f in range(1, floors):
        z = f * 3.0 + 1.5
        for c in range(cols):
            x = -W / 2 + W * (c + 0.5) / cols - (0.4 if cols == 2 else 0.0)
            kit.window(x, z, wide, 1.3, rail=rail, lit=kit.rng.random() < lit_ratio)


@fit
def zakkyo_a():
    """雑居ビルA（7階建て）: 灰色の二丁掛けタイル。1階は黒い板張りの居酒屋（赤提灯・縄のれん）"""
    kit = shops.Kit(41)
    W = 6.0
    tile = k.tex_mat("akasaka_tile_grey", "facade_tile_grey" if os.path.isdir(os.path.join(k.TEX, "facade_tile_grey")) else "painted_plaster_wall",
                     tint=(0.82, 0.8, 0.78))
    H = kit.shell(W, 7, tile, roof_ac=2, tank=True)
    black = k.mat("izakaya_board", (0.05, 0.045, 0.04), 0.7)
    for i in range(int(W / 0.2)):
        k.box("board", (0.19, 0.05, 2.75), (-W / 2 + 0.1 + i * 0.2, -0.03, 1.37), black, bevel=0.004)
    kit.storefront(W, "izakaya", seed=41, glass_w=2.4)
    rope = k.mat("nawa", (0.6, 0.48, 0.3), 0.9)
    k.cyl("nawa_rod", 0.02, 2.5, (0, -0.12, 2.35), kit.wood_dark, rot=(0, math.pi / 2, 0))
    for i in range(24):
        k.cyl("nawa", 0.012, 1.0, (-1.2 + i * 0.104, -0.12, 1.85), rope, verts=5)
    red = k.mat("aka_chochin", (0.65, 0.05, 0.03), 0.75, emit=(1.0, 0.25, 0.08), emit_strength=1.8)
    for x in (-2.3, 2.3):
        k.sphere("aka", 0.24, (x, -0.4, 2.45), red, scale=(1, 1, 1.35), segs=14, rings=9)
        k.cyl("aka_cap", 0.11, 0.06, (x, -0.4, 2.8), kit.iron, verts=10)
    _upper_windows(kit, W, 7, rail=True)
    _sign_frame(kit, W, H, side=1)
    kit.finish()
    k.save("zakkyo_a", OUT, H + 1.5, preview=PREVIEW)


@fit
def zakkyo_b():
    """雑居ビルB（6階建て）: 茶色のタイル。1階は紺ののれんの焼き鳥・ラーメン屋（青いネオン）"""
    kit = shops.Kit(42)
    W = 6.0
    tile = k.tex_mat("akasaka_tile_brown", "facade_tile_brown" if os.path.isdir(os.path.join(k.TEX, "facade_tile_brown")) else "red_brick",
                     tint=(0.9, 0.82, 0.78))
    H = kit.shell(W, 6, tile, roof_ac=1)
    kit.storefront(W, "soba", seed=42, glass_w=W - 1.2)
    navy = k.mat("noren_navy_b", (0.04, 0.06, 0.16), 0.9)
    for i in range(5):
        k.box("noren", (0.5, 0.02, 0.75), (-1.1 + i * 0.55, -0.18, 2.05), navy, bevel=0.0)
    k.box("eave", (W, 0.7, 0.12), (0, -0.35, 2.95), kit.wood_dark, bevel=0.01)
    _upper_windows(kit, W, 6, cols=2, wide=1.9)
    _sign_frame(kit, W, H, side=-1)
    kit.finish()
    k.save("zakkyo_b", OUT, H + 1.5, preview=PREVIEW)


@fit
def zakkyo_c():
    """雑居ビルC（8階建て）: 白いタイルと横長の窓。1階はガラス張りのバー（琥珀色のネオン）"""
    kit = shops.Kit(43)
    W = 6.0
    tile = k.tex_mat("akasaka_tile_white", "facade_tile_white" if os.path.isdir(os.path.join(k.TEX, "facade_tile_white")) else "painted_plaster_wall",
                     tint=(0.93, 0.93, 0.95))
    H = kit.shell(W, 8, tile, roof_ac=2, band_mat=k.mat("band_dark_c", (0.18, 0.18, 0.2), 0.4, 0.3))
    kit.storefront(W, "kissa", seed=43, glass_w=W - 0.6)
    kit.awning(W, (0.12, 0.1, 0.1), stripe=None, scallop=False)
    for f in range(1, 8):
        kit.window(-0.5, f * 3.0 + 1.5, 4.0, 1.2, sash=4, lit=kit.rng.random() < 0.65)
    _sign_frame(kit, W, H, side=1)
    kit.finish()
    k.save("zakkyo_c", OUT, H + 1.5, preview=PREVIEW)


@fit
def zakkyo_d():
    """雑居ビルD（5階建て）: クリーム色のタイルとベランダ。1階はドラッグストア（緑の十字）"""
    kit = shops.Kit(44)
    W = 6.0
    tile = k.tex_mat("akasaka_tile_cream", "facade_tile_cream" if os.path.isdir(os.path.join(k.TEX, "facade_tile_cream")) else "painted_plaster_wall",
                     tint=(0.95, 0.9, 0.85))
    H = kit.shell(W, 5, tile, roof_ac=1, tank=True)
    kit.storefront(W, "kusuri", seed=44, glass_w=W - 0.5)
    k.box("green_band", (W + 0.02, 0.12, 0.6), (0, -0.06, 2.75), k.mat("drug_green", (0.05, 0.45, 0.22), 0.4, 0.2), bevel=0.01)
    for f in range(1, 5):
        z = f * 3.0
        kit.balcony(0.0, z, W - 0.4)
        kit.window(-1.4, z + 1.25, 1.6, 1.9, lit=kit.rng.random() < 0.7)
        kit.window(1.4, z + 1.25, 1.6, 1.9, lit=kit.rng.random() < 0.7)
    _sign_frame(kit, W, H, side=-1)
    kit.finish()
    k.save("zakkyo_d", OUT, H + 1.5, preview=PREVIEW)


# ---------------------------------------------------------------- サカス前広場

@fit
def kitchen_car():
    """キッチンカー（全長4.8m）: 長い方が X。販売口（はね上げ扉・カウンター・ビールサーバー）は正面（-Y）、運転席は +X"""
    body = k.mat("kc_red", (0.62, 0.08, 0.06), 0.4, 0.2)
    cream = k.mat("kc_cream", (0.93, 0.88, 0.76), 0.45)
    dark = k.mat("kc_dark", (0.06, 0.06, 0.07), 0.6)
    chrome = k.mat("kc_chrome", (0.85, 0.86, 0.88), 0.15, 1.0)
    glass = k.mat("kc_glass", (0.08, 0.1, 0.13), 0.05, 0.6)
    tire = k.mat("kc_tire", (0.03, 0.03, 0.03), 0.8)
    warm = k.mat("kc_inside", (1.0, 0.8, 0.55), 0.5, emit=(1.0, 0.72, 0.4), emit_strength=2.2)
    bulb = k.mat("kc_bulb", (1.0, 0.9, 0.6), 0.3, emit=(1.0, 0.82, 0.45), emit_strength=8.0)
    beer = k.mat("kc_beer", (0.85, 0.5, 0.05), 0.15, emit=(0.9, 0.5, 0.05), emit_strength=0.4)
    foam = k.mat("kc_foam", (0.97, 0.95, 0.9), 0.6)
    # 荷台（厨房）: 下半分は赤、上半分はクリーム
    k.box("box_low", (3.6, 2.0, 1.0), (-0.6, 0, 1.05), body, bevel=0.04)
    k.box("box_high", (3.6, 2.0, 1.2), (-0.6, 0, 2.15), cream, bevel=0.04)
    k.box("roof", (3.7, 2.1, 0.08), (-0.6, 0, 2.79), body, bevel=0.03)
    # 運転席
    k.box("cab", (1.2, 1.9, 1.35), (1.8, 0, 1.22), body, bevel=0.12)
    k.box("cab_hood", (0.5, 1.85, 0.6), (2.45, 0, 0.85), body, bevel=0.1)
    k.box("windshield", (0.05, 1.7, 0.6), (2.39, 0, 1.6), glass, bevel=0.01, rot=(0, math.radians(-18), 0))
    for sy in (-1, 1):
        k.box("cab_window", (0.8, 0.04, 0.5), (1.85, sy * 0.95, 1.6), glass, bevel=0.01)
    k.box("bumper", (0.12, 2.0, 0.22), (2.72, 0, 0.55), chrome, bevel=0.03)
    for sy in (-0.7, 0.7):
        k.cyl("headlight", 0.1, 0.05, (2.71, sy, 0.85), bulb, rot=(0, math.pi / 2, 0), verts=16)
    k.box("under", (5.0, 1.8, 0.3), (0.05, 0, 0.5), dark, bevel=0.02)
    for x in (-1.6, 1.8):
        for sy in (-1, 1):
            k.cyl("tire", 0.36, 0.28, (x, sy * 0.92, 0.36), tire, rot=(math.pi / 2, 0, 0), verts=24)
            k.cyl("hub", 0.18, 0.3, (x, sy * 0.92, 0.36), chrome, rot=(math.pi / 2, 0, 0), verts=16)
    # 販売口: 開口の奥に灯った厨房、はね上げ扉、カウンター
    k.box("hatch_inside", (2.6, 0.02, 1.0), (-0.7, -1.015, 1.85), warm, bevel=0.0)
    k.box("hatch_frame_t", (2.8, 0.1, 0.08), (-0.7, -1.04, 2.38), chrome, bevel=0.01)
    k.box("hatch_frame_b", (2.8, 0.1, 0.08), (-0.7, -1.04, 1.32), chrome, bevel=0.01)
    for x in (-2.07, 0.67):
        k.box("hatch_frame_s", (0.08, 0.1, 1.1), (x, -1.04, 1.85), chrome, bevel=0.01)
    k.box("flap", (2.8, 0.05, 0.9), (-0.7, -1.38, 2.62), body, bevel=0.02, rot=(math.radians(62), 0, 0))
    for x in (-1.95, 0.55):
        rod("flap_strut", (x, -1.0, 2.0), (x, -1.45, 2.62), 0.015, chrome)
    k.box("counter", (2.8, 0.42, 0.06), (-0.7, -1.18, 1.3), k.tex_mat("kc_wood", "wood_floor", tint=(0.7, 0.5, 0.32)), bevel=0.01, tex_scale=1.0)
    for x in (-1.9, 0.5):
        rod("counter_brace", (x, -1.0, 1.0), (x, -1.35, 1.27), 0.015, chrome)
    # ビールサーバー（3口）とジョッキ
    k.box("server", (0.7, 0.25, 0.4), (-1.5, -1.15, 1.53), chrome, bevel=0.02)
    for i in range(3):
        x = -1.72 + i * 0.22
        rod("tap", (x, -1.27, 1.66), (x, -1.36, 1.58), 0.018, chrome)
        k.box("tap_handle", (0.04, 0.04, 0.16), (x, -1.28, 1.8), dark, bevel=0.01)
    for i, x in enumerate((-0.6, -0.35, -0.1, 0.2)):
        k.cyl("mug", 0.06, 0.15, (x, -1.15 - (i % 2) * 0.12, 1.41), beer, verts=12)
        k.cyl("mug_foam", 0.062, 0.035, (x, -1.15 - (i % 2) * 0.12, 1.5), foam, verts=12)
    # 屋根の看板（文字はゲーム側）と、はね上げ扉の縁の電球
    k.box("roof_sign", (2.6, 0.12, 0.55), (-0.6, -0.4, 3.15), k.mat("kc_sign", (0.97, 0.94, 0.86), 0.4, emit=(1.0, 0.92, 0.75), emit_strength=1.2), bevel=0.03)
    k.box("roof_sign_frame", (2.7, 0.1, 0.65), (-0.6, -0.34, 3.15), body, bevel=0.03)
    for x in (-1.6, 0.4):
        rod("sign_leg", (x, -0.36, 2.82), (x, -0.36, 2.9), 0.03, chrome)
    # はね上げ扉の先の縁（ヒンジ y=-1.0・z=2.42 から 62° 起こして 0.9m 先）に電球を並べる
    ang = math.radians(62)
    ey, ez = -1.0 - math.sin(ang) * 0.9, 2.42 + math.cos(ang) * 0.9 - 0.05
    for i in range(12):
        k.sphere("edge_bulb", 0.035, (-2.05 + i / 11 * 2.7, ey, ez), bulb, segs=8, rings=5)
    # テールランプ
    for sy in (-0.6, 0.6):
        k.box("tail", (0.04, 0.2, 0.12), (-2.42, sy, 0.9), k.mat("kc_tail", (0.8, 0.05, 0.03), 0.3, emit=(1.0, 0.1, 0.05), emit_strength=2.0), bevel=0.01)
    k.save("kitchen_car", OUT, 3.4, azim=-25, preview=PREVIEW)


def _illum_tree(name, bulb_color, seed):
    """冬枯れの木に電球を巻いたイルミネーション（高さ約5.5m）。根元は丸い植え込みの縁石"""
    rng = random.Random(seed)
    bark = k.mat("illum_bark", (0.16, 0.12, 0.1), 0.9)
    bulb = k.mat(f"illum_bulb_{name}", bulb_color, 0.3, emit=bulb_color, emit_strength=9.0)
    stone = k.mat("illum_curb", (0.55, 0.54, 0.52), 0.7)
    k.cyl("curb", 1.0, 0.4, (0, 0, 0.2), stone, verts=32)
    k.cyl("soil", 0.93, 0.04, (0, 0, 0.4), k.mat("illum_soil", (0.12, 0.09, 0.07), 0.95), verts=32)
    bulbs = []

    def branch(a, d, length, r, depth):
        b = Vector(a) + d * length
        rod("branch", a, tuple(b), r, bark, verts=7, r2=r * 0.65)
        n = int(length / 0.16)
        for i in range(1, n + 1):
            p = Vector(a) + d * (length * i / n)
            off = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized() * (r + 0.04)
            bulbs.append(p + off)
        if depth > 0:
            for _ in range(3 if depth == 2 else 2):
                nd = (d + Vector((rng.uniform(-0.8, 0.8), rng.uniform(-0.8, 0.8), rng.uniform(0.1, 0.7)))).normalized()
                branch(tuple(b), nd, length * rng.uniform(0.55, 0.7), r * 0.6, depth - 1)

    k.cyl("trunk", 0.16, 2.6, (0, 0, 1.7), bark, verts=12, r2=0.11)
    for i in range(5):
        a = i / 5 * math.tau + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, 0.8)).normalized()
        branch((0, 0, 2.6 + rng.uniform(-0.3, 0.3)), d, rng.uniform(1.5, 1.9), 0.07, 2)
    # 幹にも巻く（らせん）
    for i in range(40):
        t = i / 40
        a = t * math.tau * 6
        bulbs.append(Vector((math.cos(a) * 0.17, math.sin(a) * 0.17, 0.6 + t * 2.2)))
    for p in bulbs:
        k.sphere("bulb", 0.04, tuple(p), bulb, segs=6, rings=4)
    print("BULBS", name, len(bulbs))
    k.save(name, OUT, 6.0, preview=PREVIEW)


@fit
def illum_tree_gold():
    _illum_tree("illum_tree_gold", (1.0, 0.78, 0.4), 7)


@fit
def illum_tree_blue():
    _illum_tree("illum_tree_blue", (0.35, 0.6, 1.0), 8)


# ---------------------------------------------------------------- 殴ると飛ぶ小物

@fit
def recycle_bin():
    """分別ゴミ箱（幅0.9m・高さ1.0m）: 灰色の箱に、缶・びん（丸い口・青）とペットボトル（細い口・緑）"""
    grey = k.mat("bin_grey", (0.55, 0.57, 0.58), 0.4, 0.4)
    dark = k.mat("bin_hole", (0.02, 0.02, 0.02), 0.9)
    blue = k.mat("bin_blue", (0.1, 0.35, 0.75), 0.5)
    green = k.mat("bin_green", (0.1, 0.55, 0.25), 0.5)
    k.box("body", (0.9, 0.45, 0.95), (0, 0, 0.5), grey, bevel=0.03)
    k.box("top", (0.94, 0.5, 0.05), (0, 0, 1.0), grey, bevel=0.02)
    k.box("plinth", (0.86, 0.42, 0.06), (0, 0, 0.03), dark, bevel=0.01)
    for x, col in ((-0.22, blue), (0.22, green)):
        k.box("label", (0.36, 0.01, 0.5), (x, -0.23, 0.62), col, bevel=0.0)
    k.cyl("hole_can", 0.07, 0.02, (-0.22, -0.24, 0.78), dark, rot=(math.pi / 2, 0, 0), verts=20)
    k.box("hole_pet", (0.22, 0.02, 0.05), (0.22, -0.24, 0.78), dark, bevel=0.01)
    k.save("recycle_bin", OUT, 1.1, preview=PREVIEW)


@fit
def lit_sign():
    """電飾スタンド看板（高さ1.15m）: 黒い台座に白く光る箱。店名の文字はゲーム側で正面（-Y）に貼る"""
    dark = k.mat("ls_dark", (0.05, 0.05, 0.06), 0.5, 0.3)
    face = k.mat("ls_face", (0.98, 0.96, 0.9), 0.4, emit=(1.0, 0.95, 0.85), emit_strength=1.6)
    k.box("base", (0.46, 0.4, 0.08), (0, 0, 0.04), dark, bevel=0.01)
    k.box("post", (0.08, 0.08, 0.12), (0, 0, 0.14), dark, bevel=0.0)
    k.box("face", (0.42, 0.28, 0.92), (0, 0, 0.66), face, bevel=0.01)
    for z in (0.2, 1.12):
        k.box("cap", (0.46, 0.32, 0.04), (0, 0, z), dark, bevel=0.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box("edge", (0.03, 0.03, 0.92), (sx * 0.215, sy * 0.145, 0.66), dark, bevel=0.0)
    k.save("lit_sign", OUT, 1.2, preview=PREVIEW)


@fit
def pot_conifer():
    """針葉樹の鉢植え（高さ1.5m）: 黒い石の鉢に円すい形のコニファー"""
    pot = k.mat("pc_pot", (0.12, 0.12, 0.13), 0.55, 0.1)
    leaf = k.mat("pc_leaf", (0.07, 0.24, 0.12), 0.8)
    leaf2 = k.mat("pc_leaf2", (0.1, 0.3, 0.15), 0.8)
    k.cyl("pot", 0.26, 0.45, (0, 0, 0.225), pot, verts=20, r2=0.32)
    k.cyl("rim", 0.34, 0.05, (0, 0, 0.47), pot, verts=20)
    k.cyl("soil", 0.3, 0.02, (0, 0, 0.48), k.mat("pc_soil", (0.1, 0.07, 0.05), 0.95), verts=20)
    for i, (z, r, h) in enumerate(((0.75, 0.34, 0.55), (1.05, 0.27, 0.5), (1.32, 0.18, 0.4))):
        k.cyl("cone", r, h, (0, 0, z), leaf if i % 2 == 0 else leaf2, verts=14, r2=0.03)
    k.save("pot_conifer", OUT, 1.6, preview=PREVIEW)


for fn in REGISTRY:
    if ONLY and fn.__name__ not in ONLY:
        continue
    k.reset()
    fn()
