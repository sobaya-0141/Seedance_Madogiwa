"""ステージ5「隅田川 屋形船」の大道具・小物（花火の夜の船着き場・屋形船の座敷・屋根の上）。

正面は -Y、上は +Z、足元の中心が原点（屋形船は喫水線＝底）。1回の実行で全部を書き出す。
テクスチャは使わず単色の材質だけで作る（textures/ フォルダを増やさないため）。

- yakatabune   : 係留された屋形船の外観（全長18m・幅4.6m）。船体・障子窓の灯る客室・屋根の手すりと提灯。
                 Tripo のモデルができたら差し替える前提の仮の大道具（ゲーム側は stage_yakatabune.gd の _yakatabune() 1か所で置く）
- zabuton      : 座布団（殴ると飛ぶ）
- zataku       : 宴会の座卓（料理・お銚子・ビール瓶が載っている。固定）
- beer_crate   : ビール瓶のケース（黄色・瓶20本。殴ると飛ぶ）
- sake_crate   : お銚子の木箱（殴ると飛ぶ）
- uchiwa_stand : うちわ立て（殴ると飛ぶ）
- ukiwa_stand  : 浮き輪の掛かった柱（殴ると飛ぶ）
- oki_chochin  : 置き提灯（足付きの低い提灯。殴ると飛ぶ）
- bitt         : 係船柱（桟橋の鉄のビット。固定）
- beer_taru    : ゴールのビール樽（架台に載った大樽・注ぎ口・ジョッキ）

blender --background --python yakatabune_props.py -- --out ../models3d/blender/yakatabune [--only zabuton] [--no-preview]
"""
import math
import os
import random
import sys

import bmesh
import bpy

sys.path.insert(0, os.path.dirname(__file__))
import propkit as k  # noqa: E402

OUT = k.out_dir()
PREVIEW = "--no-preview" not in sys.argv
ONLY = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else []
random.seed(55)


def M():
    return dict(
        lacquer_red=k.mat("lacquer_red", (0.42, 0.04, 0.03), 0.35),
        lacquer_black=k.mat("lacquer_black", (0.025, 0.022, 0.02), 0.3),
        wood=k.mat("wood_brown", (0.36, 0.22, 0.12), 0.7),
        wood_light=k.mat("wood_light", (0.66, 0.5, 0.32), 0.7),
        wood_dark=k.mat("wood_dark", (0.16, 0.09, 0.05), 0.7),
        hull_white=k.mat("hull_white", (0.82, 0.82, 0.8), 0.5),
        hull_navy=k.mat("hull_navy", (0.04, 0.06, 0.14), 0.45),
        shoji=k.mat("shoji_lit", (0.95, 0.88, 0.7), 0.8, emit=(1.0, 0.82, 0.55), emit_strength=2.2),
        roof=k.mat("roof_copper", (0.12, 0.2, 0.18), 0.55, 0.3),
        lantern=k.mat("lantern_red", (0.6, 0.05, 0.03), 0.8, emit=(1.0, 0.25, 0.08), emit_strength=1.6),
        lantern_w=k.mat("lantern_white", (0.95, 0.9, 0.78), 0.8, emit=(1.0, 0.85, 0.6), emit_strength=1.8),
        brass=k.mat("brass", (0.70, 0.52, 0.22), 0.35, 1.0),
        iron=k.mat("iron_black", (0.06, 0.06, 0.065), 0.45, 0.8),
        steel=k.mat("steel", (0.65, 0.66, 0.68), 0.3, 1.0),
        amber=k.mat("bottle_glass", (0.22, 0.07, 0.01), 0.15),
        cap=k.mat("bottle_cap", (0.82, 0.6, 0.12), 0.3, 1.0),
        porcelain=k.mat("porcelain", (0.92, 0.92, 0.88), 0.25),
        indigo=k.mat("indigo_glaze", (0.08, 0.14, 0.4), 0.25),
        food_red=k.mat("food_tuna", (0.65, 0.1, 0.08), 0.4),
        food_green=k.mat("food_green", (0.25, 0.5, 0.12), 0.6),
        food_tempura=k.mat("food_tempura", (0.85, 0.62, 0.28), 0.8),
        beer=k.mat("beer", (0.85, 0.55, 0.08), 0.2, emit=(0.5, 0.3, 0.02), emit_strength=0.3),
        foam=k.mat("foam", (0.96, 0.94, 0.88), 0.6),
        glass=k.mat("glass_clear", (0.8, 0.88, 0.9), 0.08, alpha=0.4),
    )


# ---------------------------------------------------------------- 屋形船の外観

def loft(name, sections, material):
    """断面（同じ点数の輪）を順につないで閉じた形にする（船体用）"""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = [[bm.verts.new(p) for p in sec] for sec in sections]
    n = len(sections[0])
    for a, b in zip(rings[:-1], rings[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return k._finish(ob, material)


def yakatabune():
    m = M()
    L, W = 18.0, 4.6
    deck = 0.95                    # 甲板の高さ（喫水線から）
    # 船体: 船首（-Y）がせり上がって細くなる。白い舷側＋紺の帯
    secs = []
    n = 16
    for i in range(n + 1):
        t = i / n                              # 0 = 船首、1 = 船尾
        y = -L / 2 + L * t
        bow = max(0.0, 1.0 - t / 0.28)         # 船首側の 28% で細くなる
        w = W / 2 * (1.0 - 0.82 * bow ** 1.6)
        top = deck + 0.55 * bow ** 2           # 船首の反り
        bot = 0.0 + 0.5 * bow ** 1.3
        secs.append([(-w * 0.86, y, bot), (w * 0.86, y, bot), (w, y, top), (-w, y, top)])
    loft("hull", secs, m["hull_white"])
    # 紺の帯（舷側の上の縁）
    for s in (-1, 1):
        k.box("gunwale", (0.06, L * 0.72, 0.22), (s * (W / 2 + 0.01), L * 0.14, deck - 0.12), m["hull_navy"], bevel=0.01)
    k.box("deck", (W - 0.1, L * 0.74, 0.05), (0, L * 0.13, deck), m["wood_light"], bevel=0.0)
    # 客室: 腰板（朱塗り）・障子窓（灯っている）・柱（黒）
    cab_l = L * 0.66
    cab_y = L * 0.15
    cw = W - 0.5
    k.box("cabin_low", (cw, cab_l, 0.5), (0, cab_y, deck + 0.25), m["lacquer_red"], bevel=0.01)
    k.box("cabin_win", (cw - 0.04, cab_l - 0.04, 1.15), (0, cab_y, deck + 0.5 + 0.575), m["shoji"], bevel=0.0)
    k.box("cabin_top", (cw, cab_l, 0.25), (0, cab_y, deck + 1.65 + 0.125), m["lacquer_black"], bevel=0.01)
    npost = 12
    for i in range(npost + 1):
        y = cab_y - cab_l / 2 + cab_l * i / npost
        for s in (-1, 1):
            k.box("post", (0.07, 0.08, 1.15), (s * cw / 2, y, deck + 1.075), m["lacquer_black"], bevel=0.0)
        # 障子の桟（横）
    for z in (0.83, 1.12, 1.41):
        for s in (-1, 1):
            k.box("rail", (0.04, cab_l, 0.025), (s * cw / 2, cab_y, deck + z), m["wood_dark"], bevel=0.0)
    for s in (-1, 1):
        k.box("front_win", (cw - 0.4, 0.04, 1.15), (0, cab_y + s * cab_l / 2, deck + 1.075), m["shoji"], bevel=0.0)
    # 屋根（少し張り出す）と手すり
    roof_z = deck + 1.9
    k.box("roof", (W - 0.1, cab_l + 0.6, 0.12), (0, cab_y, roof_z + 0.06), m["roof"], bevel=0.02)
    for s in (-1, 1):
        k.box("roof_rail", (0.05, cab_l + 0.4, 0.05), (s * (W / 2 - 0.15), cab_y, roof_z + 0.55), m["lacquer_red"], bevel=0.005)
        for i in range(10):
            y = cab_y - cab_l / 2 + cab_l * i / 9
            k.box("rail_post", (0.05, 0.05, 0.45), (s * (W / 2 - 0.15), y, roof_z + 0.33), m["lacquer_red"], bevel=0.0)
    # 軒下の提灯（左右に一列）
    for s in (-1, 1):
        for i in range(9):
            y = cab_y - cab_l / 2 + 0.6 + (cab_l - 1.2) * i / 8
            k.sphere("lantern", 0.14, (s * (W / 2 - 0.05), y, roof_z - 0.25), m["lantern"], scale=(1, 1, 1.3), segs=12, rings=8)
    # 屋根の上の提灯の列（棒に吊るす）
    for s in (-1, 1):
        k.cyl("pole", 0.03, 1.2, (s * 0.9, cab_y - cab_l / 2 + 0.6, roof_z + 0.6), m["wood_dark"], verts=8)
        k.cyl("pole", 0.03, 1.2, (s * 0.9, cab_y + cab_l / 2 - 0.6, roof_z + 0.6), m["wood_dark"], verts=8)
        k.box("wire", (0.015, cab_l - 1.2, 0.015), (s * 0.9, cab_y, roof_z + 1.18), m["wood_dark"], bevel=0.0)
        for i in range(10):
            y = cab_y - cab_l / 2 + 0.9 + (cab_l - 1.8) * i / 9
            k.sphere("lantern_top", 0.12, (s * 0.9, y, roof_z + 1.0), m["lantern_w"] if i % 2 else m["lantern"], scale=(1, 1, 1.3), segs=12, rings=8)
    # 船首の手すりと旗竿
    k.cyl("flag_pole", 0.03, 2.2, (0, -L / 2 + 1.2, deck + 1.6), m["wood_dark"], verts=8)
    k.box("flag", (0.02, 0.6, 0.4), (0, -L / 2 + 1.5, deck + 2.45), m["lacquer_red"], bevel=0.0)
    for s in (-1, 1):
        k.box("bow_rail", (0.05, L * 0.16, 0.05), (s * W * 0.3, -L / 2 + L * 0.2, deck + 0.75), m["lacquer_red"], bevel=0.005, rot=(math.radians(-6), 0, 0))
    # 船尾の操舵室
    k.box("helm", (1.6, 1.2, 1.4), (0, L / 2 - 0.9, deck + 0.7), m["hull_white"], bevel=0.03)
    k.box("helm_win", (1.5, 1.22, 0.45), (0, L / 2 - 0.9, deck + 1.05), m["lacquer_black"], bevel=0.0)
    k.save("yakatabune", OUT, 3.5, elev=22.0, azim=-55.0, preview=PREVIEW)


# ---------------------------------------------------------------- 座敷の小物

def zabuton():
    m = M()
    cloth = k.mat("zabuton_purple", (0.32, 0.08, 0.26), 0.9)
    k.box("cushion", (0.58, 0.62, 0.09), (0, 0, 0.05), cloth, bevel=0.035)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.sphere("tassel", 0.018, (sx * 0.27, sy * 0.29, 0.07), m["brass"], segs=8, rings=6)
    k.save("zabuton", OUT, 0.2, preview=PREVIEW)


def zataku():
    """宴会の座卓（1.8m×0.9m・高さ0.35m）。刺身・天ぷら・お銚子・ビール瓶・グラス"""
    m = M()
    W, D, H = 1.8, 0.9, 0.35
    k.box("top", (W, D, 0.05), (0, 0, H - 0.025), m["lacquer_black"], bevel=0.012)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box("leg", (0.07, 0.07, H - 0.05), (sx * (W / 2 - 0.1), sy * (D / 2 - 0.1), (H - 0.05) / 2), m["lacquer_black"], bevel=0.005)
    top = H
    for i, x in enumerate((-0.6, 0.0, 0.6)):
        # 大皿（刺身・天ぷら）
        k.cyl("plate", 0.16, 0.025, (x, 0.05, top + 0.0125), m["indigo"] if i % 2 else m["porcelain"], verts=20)
        for j in range(5):
            mat = m["food_tempura"] if i == 1 else (m["food_red"] if j % 2 == 0 else m["food_green"])
            k.box("food", (0.07, 0.04, 0.03), (x - 0.08 + j * 0.04, 0.05 + random.uniform(-0.04, 0.04), top + 0.04), mat, bevel=0.01,
                  rot=(0, 0, random.uniform(-0.6, 0.6)))
    for x, y in ((-0.75, -0.28), (-0.3, 0.3), (0.3, -0.3), (0.78, 0.28)):
        # 取り皿とグラス（ビール入り）
        k.cyl("small_plate", 0.06, 0.015, (x, y, top + 0.008), m["porcelain"], verts=16)
        k.cyl("glass_beer", 0.032, 0.09, (x + 0.1, y, top + 0.045), m["beer"], verts=12)
        k.cyl("glass_foam", 0.033, 0.02, (x + 0.1, y, top + 0.1), m["foam"], verts=12)
    for x in (-0.25, 0.35):
        # ビール瓶
        k.cyl("bottle", 0.035, 0.18, (x, -0.12, top + 0.09), m["amber"], verts=10)
        k.cyl("shoulder", 0.035, 0.04, (x, -0.12, top + 0.2), m["amber"], verts=10, r2=0.015)
        k.cyl("neck", 0.015, 0.06, (x, -0.12, top + 0.25), m["amber"], verts=8)
        k.cyl("cap", 0.017, 0.012, (x, -0.12, top + 0.285), m["cap"], verts=8)
    for x in (-0.45, 0.62):
        # お銚子とお猪口
        k.cyl("tokkuri", 0.04, 0.1, (x, 0.3, top + 0.05), m["porcelain"], verts=12, r2=0.025)
        k.cyl("tokkuri_neck", 0.018, 0.04, (x, 0.3, top + 0.12), m["porcelain"], verts=10, r2=0.025)
        k.cyl("ochoko", 0.025, 0.03, (x + 0.08, 0.32, top + 0.015), m["porcelain"], verts=10, r2=0.032)
    k.save("zataku", OUT, 0.5, preview=PREVIEW)


def crate_box(W, D, H, plastic, z0=0.0):
    """樹脂のケース（取っ手の穴は省略、上端のふちと中の瓶）"""
    m = M()
    t = 0.02
    k.box("floor", (W, D, 0.02), (0, 0, z0 + 0.01), plastic, bevel=0.0)
    for s in (-1, 1):
        k.box("wall_x", (W, t, H), (0, s * (D / 2 - t / 2), z0 + H / 2), plastic, bevel=0.004)
        k.box("wall_y", (t, D, H), (s * (W / 2 - t / 2), 0, z0 + H / 2), plastic, bevel=0.004)
        k.box("handle_hole", (W * 0.4, 0.005, H * 0.18), (0, s * (D / 2 + 0.001), z0 + H * 0.75), m["lacquer_black"], bevel=0.0)


def beer_crate():
    m = M()
    W, D, H = 0.48, 0.36, 0.3
    plastic = k.mat("crate_yellow", (0.85, 0.55, 0.02), 0.42)
    crate_box(W, D, H, plastic)
    for i in range(5):
        for j in range(4):
            x = -W / 2 + 0.02 + (W - 0.04) * (i + 0.5) / 5
            y = -D / 2 + 0.02 + (D - 0.04) * (j + 0.5) / 4
            k.cyl("bottle", 0.03, 0.2, (x, y, 0.12), m["amber"], verts=8)
            k.cyl("neck", 0.013, 0.1, (x, y, 0.27), m["amber"], verts=8, r2=0.012)
            k.cyl("cap", 0.015, 0.015, (x, y, 0.325), m["cap"], verts=8)
    k.save("beer_crate", OUT, 0.4, preview=PREVIEW)


def sake_crate():
    """お銚子を並べた木箱"""
    m = M()
    W, D, H = 0.5, 0.36, 0.16
    for s in (-1, 1):
        k.box("side_x", (W, 0.02, H), (0, s * (D / 2 - 0.01), H / 2), m["wood_light"], bevel=0.003)
        k.box("side_y", (0.02, D, H), (s * (W / 2 - 0.01), 0, H / 2), m["wood_light"], bevel=0.003)
    k.box("floor", (W, D, 0.02), (0, 0, 0.01), m["wood_light"], bevel=0.0)
    for i in range(4):
        for j in range(3):
            x = -0.18 + i * 0.12
            y = -0.11 + j * 0.11
            k.cyl("tokkuri", 0.04, 0.12, (x, y, 0.08), m["porcelain"] if (i + j) % 2 else m["indigo"], verts=12, r2=0.024)
            k.cyl("neck", 0.018, 0.05, (x, y, 0.165), m["porcelain"] if (i + j) % 2 else m["indigo"], verts=10, r2=0.024)
    k.save("sake_crate", OUT, 0.3, preview=PREVIEW)


def uchiwa_stand():
    """うちわ立て（竹の筒に、紺・朱・白のうちわを数本）"""
    m = M()
    bamboo = k.mat("bamboo", (0.62, 0.55, 0.28), 0.6)
    k.cyl("tube", 0.09, 0.55, (0, 0, 0.275), bamboo, verts=16)
    k.cyl("base", 0.16, 0.04, (0, 0, 0.02), m["wood_dark"], verts=16)
    fans = [k.mat("uchiwa_navy", (0.06, 0.1, 0.35), 0.8), k.mat("uchiwa_red", (0.7, 0.08, 0.05), 0.8),
            k.mat("uchiwa_white", (0.92, 0.9, 0.84), 0.8), k.mat("uchiwa_gold", (0.85, 0.6, 0.15), 0.8)]
    for i in range(5):
        a = (i - 2) * 0.32
        x = math.sin(a) * 0.12
        k.cyl("handle", 0.008, 0.4, (x * 0.6, 0, 0.58), bamboo, verts=6, rot=(0, a * 0.6, 0))
        k.cyl("fan", 0.13, 0.008, (x * 1.4, 0, 0.88), fans[i % 4], verts=20, rot=(math.pi / 2, 0, a * 0.2))
    k.save("uchiwa_stand", OUT, 1.0, preview=PREVIEW)


def ukiwa_stand():
    """浮き輪（橙と白の救命浮環）を掛けた短い柱"""
    m = M()
    orange = k.mat("ukiwa_orange", (0.95, 0.35, 0.03), 0.5)
    white = k.mat("ukiwa_white", (0.92, 0.92, 0.9), 0.5)
    k.box("post", (0.1, 0.1, 1.1), (0, 0.08, 0.55), m["wood"], bevel=0.01)
    k.box("foot", (0.4, 0.4, 0.05), (0, 0.08, 0.025), m["wood"], bevel=0.01)
    seg = 16
    for i in range(seg):
        a = i / seg * math.tau
        x, z = math.cos(a) * 0.3, 0.7 + math.sin(a) * 0.3
        k.cyl("ring", 0.08, 2 * math.pi * 0.3 / seg + 0.01, (x, 0, z), orange if (i // 4) % 2 == 0 else white, verts=12,
              rot=(0, -a, 0))
    k.save("ukiwa_stand", OUT, 1.2, preview=PREVIEW)


def oki_chochin():
    """置き提灯（黒い脚の台に白と赤の提灯）"""
    m = M()
    for s in (-1, 1):
        k.box("leg", (0.04, 0.04, 0.5), (s * 0.14, 0, 0.25), m["lacquer_black"], bevel=0.004)
    k.box("base", (0.4, 0.3, 0.04), (0, 0, 0.02), m["lacquer_black"], bevel=0.008)
    k.box("bar", (0.32, 0.04, 0.04), (0, 0, 0.5), m["lacquer_black"], bevel=0.004)
    k.cyl("ring_lo", 0.11, 0.04, (0, 0, 0.54), m["lacquer_black"], verts=20)
    k.sphere("paper", 0.18, (0, 0, 0.78), m["lantern_w"], scale=(1, 1, 1.25), segs=20, rings=12)
    k.cyl("band", 0.183, 0.07, (0, 0, 0.78), m["lantern"], verts=20)
    k.cyl("ring_hi", 0.09, 0.04, (0, 0, 1.0), m["lacquer_black"], verts=20)
    k.save("oki_chochin", OUT, 1.1, preview=PREVIEW)


def bitt():
    """係船柱（双柱のビット）"""
    m = M()
    k.box("base", (0.7, 0.36, 0.08), (0, 0, 0.04), m["iron"], bevel=0.01)
    for s in (-1, 1):
        k.cyl("post", 0.11, 0.42, (s * 0.2, 0, 0.29), m["iron"], verts=16)
        k.cyl("cap", 0.14, 0.05, (s * 0.2, 0, 0.52), m["iron"], verts=16)
    rope = k.mat("rope", (0.72, 0.62, 0.42), 0.9)
    k.torus("rope_loop", 0.24, 0.025, (0, 0, 0.3), rope, rot=(0, 0, 0), major=24, minor=6)
    k.save("bitt", OUT, 0.6, preview=PREVIEW)


def beer_taru():
    """ゴール: 架台に載った大きなビール樽（横置き）と真鍮の注ぎ口・受け皿・ジョッキ"""
    m = M()
    staves = k.mat("taru_wood", (0.55, 0.34, 0.16), 0.65)
    hoop = m["iron"]
    # 架台
    for s in (-1, 1):
        k.box("trestle", (0.12, 1.1, 0.7), (s * 0.55, 0, 0.35), m["wood_dark"], bevel=0.02)
    k.box("trestle_bar", (1.2, 0.1, 0.1), (0, 0, 0.12), m["wood_dark"], bevel=0.01)
    # 樽（横置き。軸は X）
    n = 10
    L = 1.4
    for i in range(n):
        x0, x1 = -L / 2 + L * i / n, -L / 2 + L * (i + 1) / n
        r0 = 0.48 + 0.08 * math.sin(math.pi * (i / n))
        r1 = 0.48 + 0.08 * math.sin(math.pi * ((i + 1) / n))
        k.cyl("stave", r0, L / n + 0.002, ((x0 + x1) / 2, 0, 1.15), staves, verts=28, r2=r1, rot=(0, math.pi / 2, 0))
    for x in (-0.6, -0.38, 0.38, 0.6):
        r = 0.48 + 0.08 * math.sin(math.pi * (x + L / 2) / L) + 0.01
        k.torus("hoop", r, 0.018, (x, 0, 1.15), hoop, rot=(0, math.pi / 2, 0), major=32, minor=6)
    for s in (-1, 1):
        k.cyl("head", 0.47, 0.03, (s * L / 2, 0, 1.15), m["wood_light"], verts=28, rot=(0, math.pi / 2, 0))
    # 注ぎ口（樽の正面＝ -Y 側）と受け皿
    k.cyl("tap_body", 0.04, 0.16, (0, -0.6, 1.0), m["brass"], verts=12, rot=(math.pi / 2, 0, 0))
    k.cyl("tap_spout", 0.025, 0.12, (0, -0.68, 0.93), m["brass"], verts=10)
    k.box("tap_lever", (0.03, 0.03, 0.18), (0, -0.66, 1.12), m["lacquer_black"], bevel=0.005)
    k.box("drip_tray", (0.4, 0.3, 0.04), (0, -0.7, 0.62), m["steel"], bevel=0.008)
    k.box("tray_stand", (0.36, 0.26, 0.6), (0, -0.7, 0.3), m["wood_dark"], bevel=0.01)
    # ジョッキ（受け皿の上）
    k.cyl("mug_beer", 0.06, 0.14, (0.0, -0.72, 0.71), m["beer"], verts=16)
    k.cyl("mug_foam", 0.062, 0.03, (0.0, -0.72, 0.795), m["foam"], verts=16)
    k.torus("mug_handle", 0.04, 0.01, (0.075, -0.72, 0.71), m["glass"], rot=(math.pi / 2, 0, 0), major=12, minor=6)
    k.save("beer_taru", OUT, 1.8, preview=PREVIEW)


for fn in (yakatabune, zabuton, zataku, beer_crate, sake_crate, uchiwa_stand, ukiwa_stand, oki_chochin, bitt, beer_taru):
    if ONLY and fn.__name__ not in ONLY:
        continue
    k.reset()
    fn()
