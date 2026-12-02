"""河川敷BBQステージ（そば屋無双 ステージ6）の大道具・小物。
駐車場（管理事務所・案内看板）→ BBQ広場（タープ・グリル・キャンプ椅子・クーラーボックス）→ 鉄橋の下（鉄道の鉄橋・電車・葦・大きなBBQコンロ）。

正面は -Y、上は +Z、足元の中心が原点。1回の実行で全部を書き出す。
blender --background --python bbq_props.py -- --out <dir> [--no-preview] [--only camp_chair_green,truss_span]
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import propkit as k  # noqa: E402

OUT = k.out_dir()
PREVIEW = "--no-preview" not in sys.argv
ONLY = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else []
random.seed(66)


def M():
    return dict(
        alu=k.mat("aluminum", (0.78, 0.79, 0.8), 0.32, 1.0),
        steel=k.mat("steel", (0.62, 0.63, 0.65), 0.3, 1.0),
        black=k.mat("black_steel", (0.04, 0.04, 0.045), 0.45, 0.5),
        plastic_white=k.mat("plastic_white", (0.92, 0.92, 0.9), 0.4),
        wood=k.tex_mat("wood", "wood_floor", tint=(0.8, 0.6, 0.42)),
        brick=k.tex_mat("brick", "red_brick"),
        plaster=k.tex_mat("plaster", "painted_plaster_wall", tint=(0.95, 0.93, 0.86)),
        ember=k.mat("ember", (0.9, 0.3, 0.05), 0.6, emit=(1.0, 0.35, 0.05), emit_strength=4.0),
        charcoal=k.mat("charcoal", (0.05, 0.045, 0.04), 0.9),
        meat=k.mat("meat", (0.55, 0.16, 0.1), 0.55),
        meat_grilled=k.mat("meat_grilled", (0.36, 0.14, 0.07), 0.5),
        fat=k.mat("fat", (0.92, 0.85, 0.75), 0.5),
        corn=k.mat("corn", (0.95, 0.75, 0.2), 0.5),
        pepper=k.mat("pepper", (0.1, 0.45, 0.1), 0.35),
        onion=k.mat("onion", (0.92, 0.88, 0.78), 0.45),
        sausage=k.mat("sausage", (0.62, 0.3, 0.15), 0.35),
        can_gold=k.mat("can_gold", (0.85, 0.7, 0.25), 0.25, 1.0),
        can_silver=k.mat("can_silver", (0.82, 0.83, 0.85), 0.22, 1.0),
        paper=k.mat("paper_plate", (0.96, 0.96, 0.94), 0.8),
        glass=k.mat("dark_glass", (0.08, 0.1, 0.12), 0.08, 0.6),
    )


# ---------------------------------------------------------------- BBQ広場の小物

def camp_chair(name, color):
    """折りたたみのキャンプ椅子（座面の高さ0.44m。座る人の Sitting_Idle に合わせる）"""
    m = M()
    fab = k.mat("chair_" + name, color, 0.85)
    # 脚（X 字に交差する前後のフレーム）
    for sx in (-0.27, 0.27):
        for a in (0.45, -0.45):
            k.cyl("leg", 0.012, 0.66, (sx, 0, 0.26), m["alu"], verts=8, rot=(a, 0, 0))
        k.cyl("foot", 0.012, 0.56, (sx, 0, 0.012), m["alu"], verts=8, rot=(math.pi / 2, 0, 0))
    # 座面（たるんだ布）と背もたれ
    k.box("seat", (0.52, 0.46, 0.04), (0, -0.02, 0.43), fab, bevel=0.015)
    k.box("back", (0.52, 0.04, 0.5), (0, 0.24, 0.72), fab, bevel=0.015, rot=(-0.18, 0, 0))
    for sx in (-0.27, 0.27):
        k.cyl("back_post", 0.012, 0.56, (sx, 0.25, 0.72), m["alu"], verts=8, rot=(-0.18, 0, 0))
        # ひじ掛け（布）
        k.box("arm", (0.07, 0.42, 0.03), (sx * 1.04, 0.0, 0.62), fab, bevel=0.01)
    # ドリンクホルダー（缶ビール入り）
    k.cyl("holder", 0.045, 0.08, (0.34, -0.12, 0.6), fab, verts=12)
    k.cyl("can", 0.033, 0.12, (0.34, -0.12, 0.64), m["can_gold"], verts=12)
    k.save(name, OUT, 0.95, preview=PREVIEW)


def cooler_box(name, color):
    m = M()
    body = k.mat("cooler_" + name, color, 0.45)
    k.box("body", (0.62, 0.4, 0.36), (0, 0, 0.2), body, bevel=0.03)
    k.box("lid", (0.64, 0.42, 0.07), (0, 0, 0.415), m["plastic_white"], bevel=0.025)
    k.box("base", (0.6, 0.38, 0.03), (0, 0, 0.015), m["plastic_white"], bevel=0.01)
    for sx in (-0.33, 0.33):
        k.box("handle_mount", (0.03, 0.08, 0.06), (sx, 0, 0.33), m["plastic_white"], bevel=0.008)
    k.box("handle", (0.7, 0.03, 0.025), (0, 0, 0.47), m["plastic_white"], bevel=0.008)
    k.box("drain", (0.04, 0.02, 0.03), (0.22, -0.205, 0.06), m["plastic_white"], bevel=0.005)
    k.save(name, OUT, 0.5, preview=PREVIEW)


def charcoal_bag():
    """木炭の紙袋（口を折った茶色い袋に黒い帯）"""
    kraft = k.mat("kraft", (0.62, 0.47, 0.3), 0.9)
    band = k.mat("bag_band", (0.08, 0.07, 0.07), 0.8)
    red = k.mat("bag_red", (0.7, 0.08, 0.05), 0.7)
    k.box("bag", (0.38, 0.18, 0.5), (0, 0, 0.25), kraft, bevel=0.02)
    k.box("fold", (0.39, 0.12, 0.06), (0, 0, 0.53), kraft, bevel=0.015)
    k.box("band", (0.385, 0.185, 0.16), (0, 0, 0.27), band, bevel=0.012)
    k.box("mark", (0.12, 0.005, 0.1), (0, -0.095, 0.27), red, bevel=0.0)
    k.save("charcoal_bag", OUT, 0.6, preview=PREVIEW)


def beach_ball():
    """ビーチボール（6色の舟形の張り合わせ・直径0.5m）"""
    cols = [(0.95, 0.15, 0.12), (0.98, 0.98, 0.96), (0.1, 0.35, 0.9), (0.98, 0.8, 0.1), (0.15, 0.7, 0.3), (0.98, 0.98, 0.96)]
    mats = [k.mat("ball_%d" % i, c, 0.3) for i, c in enumerate(cols)]
    ob = k.sphere("ball", 0.25, (0, 0, 0.25), None, segs=36, rings=18)
    for mm in mats:
        ob.data.materials.append(mm)
    for p in ob.data.polygons:
        c = p.center
        a = math.atan2(c.y, c.x) % math.tau
        p.material_index = int(a / (math.tau / 6)) % 6
        if abs(c.z) > 0.235:
            p.material_index = 1   # 極の白い丸
    k.save("beach_ball", OUT, 0.5, preview=PREVIEW)


def camp_table():
    """ロールテーブル（アルミの天板・X 字の脚）。紙皿・缶ビール・ペットボトル付き"""
    m = M()
    for i in range(9):
        k.box("slat", (0.1, 0.62, 0.025), (-0.4 + i * 0.1, 0, 0.7), m["alu"], bevel=0.006)
    for sy in (-0.28, 0.28):
        k.box("rail", (0.92, 0.03, 0.03), (0, sy, 0.675), m["alu"], bevel=0.005)
    for sx in (-0.4, 0.4):
        for a in (0.55, -0.55):
            k.cyl("leg", 0.012, 0.82, (sx, 0, 0.34), m["alu"], verts=8, rot=(a, 0, 0))
    for x, y in ((-0.25, -0.12), (0.18, 0.1)):
        k.cyl("plate", 0.11, 0.012, (x, y, 0.72), m["paper"], verts=20, r2=0.12)
        k.box("meat_on_plate", (0.08, 0.05, 0.012), (x, y, 0.73), m["meat_grilled"], bevel=0.005)
    for i, (x, y) in enumerate(((0.3, -0.18), (0.36, -0.08), (-0.05, 0.2), (-0.35, 0.18))):
        k.cyl("can", 0.033, 0.12, (x, y, 0.775), m["can_gold"] if i % 2 == 0 else m["can_silver"], verts=12)
    k.cyl("bottle", 0.045, 0.26, (0.0, -0.18, 0.845), k.mat("pet_tea", (0.55, 0.42, 0.15), 0.2), verts=14)
    k.cyl("cap", 0.02, 0.03, (0.0, -0.18, 0.99), m["plastic_white"], verts=10)
    k.save("camp_table", OUT, 1.0, preview=PREVIEW)


def tarp_tent(name, color):
    """ワンタッチのタープテント（3m 四方・高さ2.6m）。屋根はゆるい四角錐、縁に垂れ幕"""
    m = M()
    fab = k.mat("tarp_" + name, color, 0.85)
    s = 1.45
    for sx in (-s, s):
        for sy in (-s, s):
            k.box("leg", (0.05, 0.05, 2.2), (sx, sy, 1.1), m["steel"], bevel=0.006)
            k.box("foot", (0.14, 0.14, 0.02), (sx, sy, 0.01), m["steel"], bevel=0.004)
    # 骨組みの梁（X 字）
    for a in (math.pi / 4, -math.pi / 4):
        k.box("truss", (4.1, 0.03, 0.03), (0, 0, 2.15), m["steel"], bevel=0.0, rot=(0, 0, a))
    # 屋根（四角錐）
    k.cyl("roof", 2.15, 0.45, (0, 0, 2.42), fab, verts=4, r2=0.05, rot=(0, 0, math.pi / 4))
    # 垂れ幕（4辺）
    for i in range(4):
        a = i * math.pi / 2
        x, y = math.sin(a) * 1.5, -math.cos(a) * 1.5
        k.scallop_cloth("valance", 3.0, 0.22, (x, y, 2.2), fab, n=6, depth=0.01, rot_z=a)
    k.save(name, OUT, 2.7, preview=PREVIEW)


def _food_on_grate(m, x0, x1, y0, y1, z, n=10):
    """網の上の肉・野菜（ランダムに並べる）"""
    for i in range(n):
        x = random.uniform(x0, x1)
        y = random.uniform(y0, y1)
        kind = i % 6
        r = random.uniform(-0.6, 0.6)
        if kind in (0, 1):
            k.box("meat", (0.12, 0.08, 0.015), (x, y, z + 0.01), m["meat"] if kind == 0 else m["meat_grilled"], bevel=0.006, rot=(0, 0, r))
            k.box("fat", (0.12, 0.012, 0.016), (x, y + 0.035, z + 0.01), m["fat"], bevel=0.004, rot=(0, 0, r))
        elif kind == 2:
            k.cyl("corn", 0.03, 0.16, (x, y, z + 0.03), m["corn"], verts=10, rot=(0, math.pi / 2, r))
        elif kind == 3:
            k.cyl("pepper", 0.025, 0.09, (x, y, z + 0.025), m["pepper"], verts=10, rot=(0, math.pi / 2, r))
        elif kind == 4:
            k.cyl("onion", 0.04, 0.02, (x, y, z + 0.01), m["onion"], verts=14)
        else:
            k.cyl("sausage", 0.016, 0.12, (x, y, z + 0.016), m["sausage"], verts=10, rot=(0, math.pi / 2, r))


def bbq_grill():
    """キャンプ用の角型BBQグリル（脚付き・幅0.9m）。網の上に肉と野菜、炭が赤く光る"""
    m = M()
    for sx in (-0.38, 0.38):
        for sy in (-0.18, 0.18):
            k.cyl("leg", 0.014, 0.62, (sx, sy, 0.31), m["steel"], verts=8)
    k.box("shelf_low", (0.8, 0.38, 0.015), (0, 0, 0.2), m["steel"], bevel=0.003)
    # 火床（黒い鋼板の箱。上だけ開いている）
    k.box("fire_bottom", (0.84, 0.42, 0.02), (0, 0, 0.62), m["black"], bevel=0.005)
    for sx in (-0.42, 0.42):
        k.box("fire_side", (0.02, 0.42, 0.2), (sx, 0, 0.72), m["black"], bevel=0.004)
    for sy in (-0.21, 0.21):
        k.box("fire_front", (0.86, 0.02, 0.2), (0, sy, 0.72), m["black"], bevel=0.004)
    # 炭（赤く光るおき火と黒い炭）
    for i in range(26):
        x, y = random.uniform(-0.36, 0.36), random.uniform(-0.16, 0.16)
        k.box("coal", (0.05, 0.04, 0.035), (x, y, 0.65), m["ember"] if i % 3 else m["charcoal"], bevel=0.01, rot=(0, 0, random.uniform(0, 3)))
    # 網
    for i in range(18):
        k.box("grate", (0.008, 0.4, 0.008), (-0.4 + i * 0.047, 0, 0.8), m["steel"], bevel=0.0)
    _food_on_grate(m, -0.33, 0.33, -0.13, 0.13, 0.81, 14)
    # 横の棚（トング付き）
    k.box("side_shelf", (0.3, 0.38, 0.015), (0.58, 0, 0.78), m["steel"], bevel=0.003)
    k.box("tongs", (0.26, 0.025, 0.012), (0.6, -0.08, 0.795), m["steel"], bevel=0.003, rot=(0, 0, 0.3))
    k.save("bbq_grill", OUT, 1.0, preview=PREVIEW)


def bbq_stove_big():
    """鉄橋の下の大きなBBQコンロ（ゴール）。レンガ積みの台（幅2.8m）に鉄板と網、焚き口が赤く光る"""
    m = M()
    k.box("base", (2.8, 1.2, 0.8), (0, 0, 0.4), m["brick"], bevel=0.02, tex_scale=1.0)
    # 焚き口（正面の暗い穴と、おき火）
    k.box("mouth", (1.6, 0.06, 0.34), (0, -0.59, 0.36), m["charcoal"], bevel=0.01)
    for i in range(10):
        k.box("mouth_ember", (0.12, 0.04, 0.06), (-0.65 + i * 0.145, -0.6, 0.23 + (i % 2) * 0.04), m["ember"], bevel=0.01)
    # 天板の縁（鋼）と、左の鉄板・右の網
    k.box("rim", (2.9, 1.3, 0.06), (0, 0, 0.83), m["steel"], bevel=0.01)
    k.box("plate", (1.2, 1.0, 0.03), (-0.68, 0, 0.875), m["black"], bevel=0.01)
    for i in range(24):
        k.box("grate", (0.012, 1.0, 0.012), (0.12 + i * 0.05, 0, 0.88), m["steel"], bevel=0.0)
    for i in range(30):
        x, y = random.uniform(0.15, 1.3), random.uniform(-0.42, 0.42)
        k.box("coal", (0.07, 0.05, 0.04), (x, y, 0.85), m["ember"] if i % 3 else m["charcoal"], bevel=0.012, rot=(0, 0, random.uniform(0, 3)))
    _food_on_grate(m, 0.2, 1.25, -0.4, 0.4, 0.89, 22)
    # 鉄板の上は焼きそば（麺の山と、キャベツ）
    noodle = k.mat("yakisoba", (0.62, 0.38, 0.16), 0.6)
    cabbage = k.mat("cabbage", (0.55, 0.78, 0.35), 0.6)
    k.sphere("yakisoba", 0.35, (-0.68, 0, 0.89), noodle, scale=(1.2, 1.0, 0.18), segs=20, rings=10)
    for i in range(10):
        k.box("cabbage", (0.06, 0.05, 0.012), (-0.68 + random.uniform(-0.35, 0.35), random.uniform(-0.3, 0.3), 0.95), cabbage, bevel=0.004, rot=(0, 0, random.uniform(0, 3)))
    k.box("spatula", (0.1, 0.25, 0.01), (-1.15, -0.3, 0.9), m["steel"], bevel=0.003, rot=(0, 0, 0.4))
    # 煙突（後ろ）
    k.cyl("chimney", 0.12, 1.3, (1.2, 0.5, 1.5), m["black"], verts=16)
    k.cyl("chimney_cap", 0.18, 0.06, (1.2, 0.5, 2.18), m["black"], verts=16, r2=0.05)
    k.save("bbq_stove_big", OUT, 2.2, preview=PREVIEW)


# ---------------------------------------------------------------- 駐車場

def mgmt_hut():
    """河川敷の管理事務所（プレハブ小屋・幅4m・奥行き2.6m）。正面に窓、横に戸、屋根の上にエアコンの室外機"""
    m = M()
    blue = k.mat("hut_roof", (0.18, 0.32, 0.5), 0.6, 0.2)
    trim = k.mat("hut_trim", (0.55, 0.56, 0.58), 0.4, 0.6)
    k.box("walls", (4.0, 2.6, 2.5), (0, 0, 1.3), m["plaster"], bevel=0.02, tex_scale=2.0)
    k.box("plinth", (4.1, 2.7, 0.12), (0, 0, 0.06), k.mat("concrete_plinth", (0.6, 0.6, 0.58), 0.85), bevel=0.01)
    k.box("roof", (4.5, 3.1, 0.14), (0, 0, 2.62), blue, bevel=0.02, rot=(0.05, 0, 0))
    # 正面の窓（アルミサッシ）とカウンター
    k.box("win_frame", (2.2, 0.06, 1.1), (-0.5, -1.31, 1.45), trim, bevel=0.01)
    k.box("win_glass", (2.08, 0.04, 0.98), (-0.5, -1.33, 1.45), m["glass"], bevel=0.0)
    k.box("win_mullion", (0.04, 0.05, 1.0), (-0.5, -1.345, 1.45), trim, bevel=0.0)
    k.box("counter", (2.3, 0.3, 0.05), (-0.5, -1.45, 0.88), trim, bevel=0.01)
    # 戸（右）
    k.box("door", (0.85, 0.06, 2.0), (1.35, -1.31, 1.12), trim, bevel=0.01)
    k.box("door_glass", (0.5, 0.04, 0.7), (1.35, -1.33, 1.6), m["glass"], bevel=0.0)
    k.box("knob", (0.04, 0.06, 0.04), (1.05, -1.36, 1.05), m["steel"], bevel=0.008)
    # 看板の板（文字はゲーム側で書く）
    k.box("plate", (2.0, 0.05, 0.36), (-0.5, -1.33, 2.25), k.mat("hut_plate", (0.95, 0.95, 0.93), 0.5), bevel=0.01)
    # 室外機（横の壁際）
    k.box("ac", (0.8, 0.3, 0.6), (-1.6, 1.5, 0.42), m["plastic_white"], bevel=0.02)
    k.cyl("ac_fan", 0.2, 0.02, (-1.75, 1.66, 0.42), m["black"], verts=20, rot=(math.pi / 2, 0, 0))
    # 雨どい
    k.cyl("gutter", 0.04, 2.6, (2.05, -1.35, 1.3), trim, verts=10)
    k.save("mgmt_hut", OUT, 2.8, preview=PREVIEW)


def info_board():
    """案内看板（2本の支柱に白い板・緑の縁。文字はゲーム側で板の正面 = z 0.05 より手前に書く）"""
    m = M()
    green = k.mat("board_green", (0.1, 0.42, 0.25), 0.5)
    for sx in (-0.8, 0.8):
        k.box("post", (0.08, 0.08, 2.3), (sx, 0, 1.15), green, bevel=0.01)
    k.box("frame", (1.84, 0.06, 1.24), (0, 0, 1.6), green, bevel=0.012)
    k.box("board", (1.74, 0.07, 1.14), (0, 0, 1.6), m["plastic_white"], bevel=0.005)
    k.box("cap", (1.92, 0.14, 0.05), (0, 0, 2.25), green, bevel=0.01)
    k.save("info_board", OUT, 2.4, preview=PREVIEW)


# ---------------------------------------------------------------- 鉄橋・電車・葦

def truss_span():
    """鉄道の鉄橋の1径間（長さ30m・ワーレントラス・高さ6.4m・単線）。長さは X 方向、原点は床版の下端の中心"""
    paint = k.mat("truss_paint", (0.42, 0.14, 0.09), 0.55, 0.3)
    deck = k.mat("deck_concrete", (0.55, 0.54, 0.52), 0.85)
    ballast = k.mat("ballast", (0.36, 0.34, 0.32), 0.95)
    sleeper = k.mat("sleeper", (0.3, 0.28, 0.26), 0.9)
    rail = k.mat("rail", (0.5, 0.48, 0.46), 0.3, 1.0)
    L, W, H, z0 = 30.0, 6.2, 6.4, 0.7
    n = 6
    dx = L / n
    k.box("deck", (L, W + 0.4, 0.7), (0, 0, 0.35), deck, bevel=0.03)
    k.box("ballast", (L, 3.0, 0.25), (0, 0, 0.82), ballast, bevel=0.05)
    for i in range(int(L / 0.6)):
        k.box("sleeper", (0.22, 2.4, 0.12), (-L / 2 + 0.3 + i * 0.6, 0, 0.97), sleeper, bevel=0.0)
    for sy in (-0.72, 0.72):
        k.box("rail", (L, 0.08, 0.14), (0, sy, 1.1), rail, bevel=0.0)
    for side in (-W / 2, W / 2):
        # 下弦材・上弦材
        k.box("chord_low", (L, 0.5, 0.6), (0, side, z0 + 0.3), paint, bevel=0.02)
        k.box("chord_top", (L - 2 * dx + 0.4, 0.5, 0.5), (0, side, z0 + H), paint, bevel=0.02)
        for i in range(n + 1):
            x = -L / 2 + i * dx
            if 0 < i < n:
                k.box("vertical", (0.3, 0.4, H), (x, side, z0 + H / 2), paint, bevel=0.01)
        # 斜材（ワーレン: V 字に交互）
        for i in range(n):
            xa = -L / 2 + i * dx
            xb = xa + dx
            if i == 0:
                a, b = (xa, z0 + 0.3), (xb, z0 + H)        # 端の斜材（端柱）
            elif i == n - 1:
                a, b = (xa, z0 + H), (xb, z0 + 0.3)
            elif i % 2 == 1:
                a, b = (xa, z0 + H), (xb, z0 + 0.3)
            else:
                a, b = (xa, z0 + 0.3), (xb, z0 + H)
            ln = math.hypot(b[0] - a[0], b[1] - a[1])
            ang = -math.atan2(b[1] - a[1], b[0] - a[0])
            k.box("diagonal", (ln, 0.42, 0.42 if i in (0, n - 1) else 0.32), ((a[0] + b[0]) / 2, side, (a[1] + b[1]) / 2), paint, bevel=0.01, rot=(0, ang, 0))
        # 高欄（下弦材の外側の手すり）
        k.box("handrail", (L, 0.06, 0.06), (0, side * 1.12, z0 + 1.3), paint, bevel=0.0)
    # 上横構（上弦材どうしをつなぐ梁と X 字の筋かい）
    for i in range(1, n):
        x = -L / 2 + i * dx
        k.box("top_beam", (0.3, W, 0.35), (x, 0, z0 + H), paint, bevel=0.01)
    for i in range(1, n - 1):
        xa = -L / 2 + i * dx
        ln = math.hypot(dx, W)
        for s in (1, -1):
            k.box("brace", (ln, 0.12, 0.12), (xa + dx / 2, 0, z0 + H + 0.05), paint, bevel=0.0, rot=(0, 0, s * math.atan2(W, dx)))
    # 架線柱（門型）
    for x in (-L / 2 + dx, L / 2 - dx):
        k.box("cat_beam", (0.15, W, 0.15), (x, 0, z0 + H - 0.9), paint, bevel=0.0)
    k.box("catenary", (L, 0.03, 0.03), (0, 0, z0 + H - 1.15), rail, bevel=0.0)
    k.save("truss_span", OUT, 8.0, preview=PREVIEW, elev=12.0, azim=-25.0)


def train_car():
    """通勤電車の1両（長さ20m・ステンレスに青緑の帯）。長さは X 方向、原点はレールの上面の中心"""
    body = k.mat("train_body", (0.8, 0.81, 0.83), 0.28, 0.9)
    stripe = k.mat("train_stripe", (0.05, 0.55, 0.55), 0.4)
    window = k.mat("train_window", (0.06, 0.08, 0.1), 0.08, 0.5)
    under = k.mat("train_under", (0.12, 0.12, 0.13), 0.6, 0.4)
    door = k.mat("train_door", (0.72, 0.73, 0.75), 0.3, 0.9)
    L, W = 19.5, 2.9
    k.box("body", (L, W, 2.9), (0, 0, 2.55), body, bevel=0.12)
    k.box("roof", (L - 0.4, W - 0.3, 0.2), (0, 0, 4.05), body, bevel=0.08)
    for x in (-5.0, 5.0):
        k.box("ac_unit", (2.4, 1.6, 0.3), (x, 0, 4.25), k.mat("ac_gray", (0.6, 0.62, 0.64), 0.5), bevel=0.05)
    for side in (-W / 2 - 0.01, W / 2 + 0.01):
        k.box("stripe", (L - 0.2, 0.02, 0.22), (0, side, 1.95), stripe, bevel=0.0)
        # 窓（ドアの間に）とドア（片側4か所）
        doors = [-7.2, -2.4, 2.4, 7.2]
        for dxp in doors:
            k.box("door", (1.3, 0.03, 2.0), (dxp, side, 2.1), door, bevel=0.0)
            k.box("door_win", (0.9, 0.035, 0.75), (dxp, side, 2.75), window, bevel=0.0)
        for wx in (-9.0, -4.8, 0.0, 4.8, 9.0):
            w = 1.2 if abs(wx) > 8 else 3.0
            k.box("window", (w, 0.035, 0.85), (wx, side, 2.75), window, bevel=0.0)
    for ex in (-L / 2 - 0.01, L / 2 + 0.01):
        k.box("end_win", (0.03, 1.6, 0.9), (ex, 0, 2.8), window, bevel=0.0)
        k.box("end_stripe", (0.03, W - 0.2, 0.22), (ex, 0, 1.95), stripe, bevel=0.0)
    # 床下機器と台車（車輪）
    k.box("underframe", (L - 4.0, 2.3, 0.5), (0, 0, 0.95), under, bevel=0.02)
    for bx in (-7.0, 7.0):
        k.box("bogie", (2.6, 2.2, 0.35), (bx, 0, 0.6), under, bevel=0.03)
        for wx in (-0.9, 0.9):
            for sy in (-0.75, 0.75):
                k.cyl("wheel", 0.43, 0.12, (bx + wx, sy, 0.43), under, verts=18, rot=(math.pi / 2, 0, 0))
    k.save("train_car", OUT, 4.4, preview=PREVIEW, elev=10.0, azim=-30.0)


def reed_clump():
    """葦の株（高さ約2m）。細い葉を放射状に傾けて立て、穂を付ける"""
    leaf = k.mat("reed_leaf", (0.42, 0.52, 0.22), 0.7)
    dry = k.mat("reed_dry", (0.66, 0.6, 0.38), 0.8)
    plume = k.mat("reed_plume", (0.55, 0.42, 0.3), 0.9)
    for i in range(16):
        a = random.uniform(0, math.tau)
        r = random.uniform(0.0, 0.35)
        h = random.uniform(1.4, 2.1)
        tilt = random.uniform(0.05, 0.25)
        x, y = math.cos(a) * r, math.sin(a) * r
        cx = x + math.cos(a) * math.sin(tilt) * h / 2
        cy = y + math.sin(a) * math.sin(tilt) * h / 2
        k.cyl("stem", 0.012, h, (cx, cy, h / 2), dry if i % 4 == 0 else leaf, verts=4, r2=0.004, rot=(-math.sin(a) * tilt, math.cos(a) * tilt, 0))
        if i % 3 == 0:
            tx = x + math.cos(a) * math.sin(tilt) * h
            ty = y + math.sin(a) * math.sin(tilt) * h
            k.sphere("plume", 0.05, (tx, ty, h - 0.05), plume, scale=(0.7, 0.7, 2.6), segs=8, rings=6)
        # 葉（細長い板）
        la = a + random.uniform(-0.5, 0.5)
        k.box("leaf", (0.5, 0.025, 0.004), (x + math.cos(la) * 0.25, y + math.sin(la) * 0.25, random.uniform(0.5, 1.2)), leaf, bevel=0.0,
              rot=(0, -0.5, la))
    k.save("reed_clump", OUT, 2.1, preview=PREVIEW)


for fn in (lambda: camp_chair("camp_chair_green", (0.2, 0.42, 0.22)), lambda: camp_chair("camp_chair_blue", (0.12, 0.25, 0.55)),
           lambda: camp_chair("camp_chair_red", (0.62, 0.12, 0.08)),
           lambda: cooler_box("cooler_blue", (0.12, 0.42, 0.8)), lambda: cooler_box("cooler_red", (0.82, 0.18, 0.12)),
           charcoal_bag, beach_ball, camp_table,
           lambda: tarp_tent("tarp_blue", (0.15, 0.38, 0.7)), lambda: tarp_tent("tarp_orange", (0.92, 0.5, 0.15)),
           bbq_grill, bbq_stove_big, mgmt_hut, info_board, truss_span, train_car, reed_clump):
    name = getattr(fn, "__name__", "")
    if ONLY and name not in ONLY:
        continue
    k.reset()
    fn()
