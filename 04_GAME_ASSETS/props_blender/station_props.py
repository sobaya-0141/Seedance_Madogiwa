"""東京駅ステージ（丸の内駅前・構内コンコース・新幹線ホーム）の大道具。

正面は -Y、上は +Z、足元の中心が原点。1回の実行で全部を書き出す。
鉄道会社・実在の車両のロゴや塗装は再現しない（新幹線は「白い車体に青い帯の、先の長い高速鉄道」程度の一般的な形）。
blender --background --python station_props.py -- --out ../models3d/blender/station [--only shinkansen_head,kiosk] [--no-preview]
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bmesh  # noqa: E402
import bpy  # noqa: E402

import propkit as k  # noqa: E402

OUT = k.out_dir()
PREVIEW = "--no-preview" not in sys.argv
ONLY = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else []


def M():
    return dict(
        white=k.mat("train_white", (0.92, 0.93, 0.94), 0.25),
        blue=k.mat("train_blue", (0.04, 0.16, 0.55), 0.3),
        blue_thin=k.mat("train_blue_light", (0.15, 0.4, 0.85), 0.3),
        under=k.mat("train_under", (0.42, 0.44, 0.47), 0.5),
        win=k.mat("train_window", (0.03, 0.05, 0.08), 0.08, 0.6),
        door=k.mat("train_door", (0.8, 0.81, 0.83), 0.3),
        black=k.mat("black_plastic", (0.03, 0.03, 0.035), 0.5),
        steel=k.mat("steel", (0.62, 0.63, 0.66), 0.3, 1.0),
        steel_dark=k.mat("steel_dark", (0.15, 0.15, 0.16), 0.45, 0.8),
        head=k.mat("headlight", (1.0, 0.97, 0.9), 0.2, emit=(1.0, 0.95, 0.85), emit_strength=4.0),
        brick=k.tex_mat("brick", "red_brick"),
        stone=k.mat("white_stone", (0.86, 0.84, 0.78), 0.6),
        slate=k.mat("slate_roof", (0.2, 0.23, 0.25), 0.45, 0.3),
        window=k.mat("arch_window", (0.08, 0.1, 0.13), 0.15, 0.4),
        gold=k.mat("finial_gold", (0.85, 0.66, 0.25), 0.25, 1.0),
        gate_body=k.mat("gate_body", (0.86, 0.87, 0.88), 0.35),
        gate_top=k.mat("gate_top", (0.1, 0.32, 0.55), 0.3),
        ic_glow=k.mat("ic_glow", (0.2, 0.75, 1.0), 0.2, emit=(0.25, 0.8, 1.0), emit_strength=4.0),
        flap=k.mat("gate_flap", (0.95, 0.35, 0.1), 0.4),
        green_glow=k.mat("green_glow", (0.2, 0.9, 0.4), 0.2, emit=(0.2, 1.0, 0.4), emit_strength=3.0),
        red_paint=k.mat("wagon_red", (0.62, 0.08, 0.06), 0.4),
        can_gold=k.mat("can_gold", (0.85, 0.68, 0.25), 0.25, 1.0),
        can_silver=k.mat("can_silver", (0.78, 0.79, 0.8), 0.2, 1.0),
        coffee=k.mat("coffee_pot", (0.1, 0.08, 0.07), 0.3, 0.6),
        rubber=k.mat("tire", (0.03, 0.03, 0.03), 0.85),
        plastic_blue=k.mat("seat_blue", (0.1, 0.3, 0.65), 0.4),
        wood=k.tex_mat("wood", "wood_floor", tint=(0.62, 0.42, 0.28)),
        shelf=k.mat("shelf_white", (0.9, 0.9, 0.88), 0.5),
        glass=k.mat("glass_clear", (0.55, 0.65, 0.7), 0.05, 0.0, alpha=0.3),
        paper=k.mat("paper_band", (0.96, 0.94, 0.88), 0.8),
    )


def colored(name, rgb, rough=0.5):
    return k.mat(name, rgb, rough)


# ---------------------------------------------------------------- 新幹線（先の長い高速鉄道。一般的な形）

CAR_L = 25.0     # 1両の長さ
CAR_HW = 1.69    # 車体の半幅
Z_BOT = 0.55     # 車体の下端（レールから）
Z_TOP = 3.65     # 屋根
NOSE_L = 9.5     # 先頭のノーズの長さ


# 断面の側面に置く点の高さの割合（帯の上下の境目を必ず含める。帯がノーズの形に沿って先端まで真っすぐ流れる）
SIDE_U = [0.04, 0.09, 0.16, 0.185, 0.25, 0.31, 0.33, 0.355, 0.42, 0.5, 0.58, 0.66, 0.74, 0.82, 0.89, 0.95]
TOP_X = [0.0, 0.12, 0.24, 0.36, 0.48, 0.6, 0.7, 0.8, 0.88]
BOT_X = [0.0, 0.3, 0.6, 0.85]


def _section(a, zb, zt, n):
    """角の丸い断面（超楕円）の点列。a = 半幅、zb〜zt = 下端〜上端、n = 角の丸さ（大きいほど四角）。
    どの断面も同じ並び・同じ点数にして、隣の断面と面でつなぐ"""
    zc = (zb + zt) / 2
    b = (zt - zb) / 2
    half = []
    for x in BOT_X:
        half.append((x * a, zc - b * (1 - x ** n) ** (1 / n)))
    for u in SIDE_U:
        sv = 2 * u - 1
        half.append((a * (1 - abs(sv) ** n) ** (1 / n), zc + b * sv))
    for x in reversed(TOP_X):
        half.append((x * a, zc + b * (1 - x ** n) ** (1 / n)))
    half.sort(key=lambda p: math.atan2(p[1] - zc, p[0] / max(a, 1e-6) * b))
    # 右半分（下の中心 → 上の中心）と、左半分（上 → 下。中心の点は重ねない）
    left = [(-x, z) for x, z in reversed(half[1:-1])]
    return half + left


RING = len(BOT_X) + len(SIDE_U) + len(TOP_X) + len(BOT_X) + len(SIDE_U) + len(TOP_X) - 2


def _nose_shape(t):
    """t = 0（先端）〜1（車体の始まり）での [半幅, 下端, 上端, 丸さ]。カモノハシのように低く長い鼻先"""
    a = CAR_HW * max(0.08, min(1.0, math.sqrt(t) * 1.02))
    zb = Z_BOT + 0.25 * (1 - t) ** 2
    # 上端: 鼻先は低く平たく、運転台のあたりで盛り上がって屋根につながる
    g = t ** 1.7
    zt = 1.05 + (Z_TOP - 1.05) * (g * (1.6 - 0.6 * g))
    n = 2.2 + 1.8 * t
    return a, zb, zt, n


def train_car(name, head):
    """新幹線の1両。head=True なら -Y 側が先頭のノーズ。レール面が z=0（車輪の下端）"""
    m = M()
    y0 = -CAR_L / 2
    rings = []   # (y, [(x,z)...], t)
    if head:
        steps = 56
        for i in range(1, steps + 1):
            t = (i / steps)
            a, zb, zt, n = _nose_shape(t)
            rings.append((y0 + NOSE_L * t, _section(a, zb, zt, n), t))
        body_start = y0 + NOSE_L
    else:
        rings.append((y0, _section(CAR_HW, Z_BOT, Z_TOP, 4.0), 1.0))
        body_start = y0
    for y in [body_start + (CAR_L / 2 - body_start) * (j / 6) for j in range(1, 7)]:
        rings.append((y, _section(CAR_HW, Z_BOT, Z_TOP, 4.0), 1.0))
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    vrings = []
    for y, pts, _t in rings:
        vrings.append([bm.verts.new((x, y, z)) for x, z in pts])
    faces = []
    for r in range(len(vrings) - 1):
        a, b = vrings[r], vrings[r + 1]
        for i in range(RING):
            j = (i + 1) % RING
            f = bm.faces.new((a[i], a[j], b[j], b[i]))
            faces.append((f, rings[r][2]))
    # 先端と後端のふた
    if head:
        tip = bm.verts.new((0, y0 - 0.05, sum(p[1] for p in rings[0][1]) / RING))
        a = vrings[0]
        for i in range(RING):
            faces.append((bm.faces.new((a[(i + 1) % RING], a[i], tip)), 0.0))
    else:
        bm.faces.new(list(reversed(vrings[0])))
    bm.faces.new(vrings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    # 面ごとに色を塗り分ける: 0 白 / 1 青い帯 / 2 細い帯 / 3 床下の灰色 / 4 運転台の窓
    for f in bm.faces:
        c = f.calc_center_median()
        nrm = f.normal
        t = (c.y - y0) / NOSE_L if head else 1.0
        idx = 0
        # 断面の中での高さの割合（0 = 下端、1 = 上端）で塗り分けると、帯がノーズの形に沿って先端へ流れる
        _a, zb, zt, _n = _nose_shape(max(0.0, min(1.0, t))) if head and t < 1.0 else (CAR_HW, Z_BOT, Z_TOP, 4.0)
        u = (c.z - zb) / max(zt - zb, 0.01)
        side = abs(c.x) > _a * 0.6
        if u < 0.16:
            idx = 3
        elif 0.185 < u < 0.31 and side:
            idx = 1
        elif 0.33 < u < 0.355 and side:
            idx = 2
        if head and 0.5 < t < 0.8 and nrm.z > 0.35 and abs(c.x) < CAR_HW * 0.8 and c.z > 2.0:
            idx = 4
        f.material_index = idx
        f.smooth = True
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name + "_body", me)
    bpy.context.collection.objects.link(ob)
    for mm in (m["white"], m["blue"], m["blue_thin"], m["under"], m["win"]):
        ob.data.materials.append(mm)
    # 側面の窓の列（車体の始まりから後ろまで、1m おき）と、出入口の扉（後ろの端。中間車は両端）
    door_ys = [CAR_L / 2 - 1.6] + ([] if head else [-CAR_L / 2 + 1.6])
    wy = body_start + 1.2
    while wy < CAR_L / 2 - 0.8:
        if all(abs(wy - d) > 1.1 for d in door_ys):
            for sx in (-1, 1):
                k.box("window", (0.04, 0.62, 0.5), (sx * CAR_HW, wy, 2.35), m["win"], bevel=0.015)
        wy += 1.05
    for dy in door_ys:
        for sx in (-1, 1):
            k.box("door", (0.04, 0.95, 1.95), (sx * CAR_HW, dy, 2.05), m["door"], bevel=0.01)
            k.box("door_win", (0.05, 0.38, 0.55), (sx * CAR_HW, dy, 2.45), m["win"], bevel=0.01)
            k.box("door_step", (0.06, 1.0, 0.06), (sx * CAR_HW, dy, 1.05), m["steel"], bevel=0.005)
    # 床下の台車と車輪
    for by in (-CAR_L / 2 + 3.2, CAR_L / 2 - 3.2):
        k.box("bogie", (2.2, 3.0, 0.45), (0, by, 0.55), m["steel_dark"], bevel=0.03)
        for wyy in (-1.2, 1.2):
            for sx in (-0.75, 0.75):
                k.cyl("wheel", 0.43, 0.12, (sx, by + wyy, 0.43), m["black"], verts=20, rot=(0, math.pi / 2, 0))
    # 屋根の上の機器（中間車はパンタグラフ）
    if not head:
        k.box("panto_base", (1.2, 1.6, 0.18), (0, 4.0, Z_TOP + 0.05), m["under"], bevel=0.02)
        k.box("panto_arm", (0.06, 1.9, 0.06), (0, 4.0, Z_TOP + 0.5), m["steel_dark"], bevel=0.0, rot=(0.35, 0, 0))
        k.box("panto_head", (1.3, 0.08, 0.05), (0, 3.4, Z_TOP + 0.85), m["steel_dark"], bevel=0.0)
    # 連結部の幌（後ろの端。中間車は両端）
    for ey in ([CAR_L / 2] if head else [-CAR_L / 2, CAR_L / 2]):
        k.box("gangway", (2.4, 0.3, 2.6), (0, ey, 2.1), m["black"], bevel=0.05)
    if head:
        # 前照灯（鼻先の左右）
        for sx in (-1, 1):
            t = 0.22
            a, zb, zt, _n = _nose_shape(t)
            k.box("headlight", (0.32, 0.5, 0.1), (sx * a * 0.62, y0 + NOSE_L * t, (zb + zt) / 2 + 0.08), m["head"], bevel=0.02, rot=(0.25, 0, sx * 0.4))
    k.save(name, OUT, 12.0, preview=PREVIEW, azim=-50, elev=14)


# ---------------------------------------------------------------- 赤レンガの駅舎のドーム屋根の塔

def station_tower():
    m = M()
    w = 7.0
    hb = 15.0
    k.box("tower", (w, w, hb), (0, 0, hb / 2), m["brick"], bevel=0.0, tex_scale=2.0)
    # 白い石の帯（赤レンガの駅舎らしい横縞）
    for z in (0.5, 4.6, 9.2, hb - 0.5):
        k.box("band", (w + 0.16, w + 0.16, 0.35 if z > 1 else 1.0), (0, 0, z), m["stone"], bevel=0.02)
    for c in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        k.box("quoin", (0.6, 0.6, hb), (c[0] * (w / 2 - 0.2), c[1] * (w / 2 - 0.2), hb / 2), m["stone"], bevel=0.02)
    # 窓（縦長・上部は半円）を4面に
    for side in range(4):
        rot = side * math.pi / 2
        for z in (2.8, 7.0, 11.6):
            for o in (-1.6, 0.0, 1.6):
                x, y = o, -w / 2 - 0.02
                cx = x * math.cos(rot) - y * math.sin(rot)
                cy = x * math.sin(rot) + y * math.cos(rot)
                k.box("win", (0.9, 0.08, 1.8), (cx, cy, z), m["window"], bevel=0.0, rot=(0, 0, rot))
                k.cyl("win_arch", 0.45, 0.08, (cx, cy, z + 0.9), m["window"], verts=16, rot=(math.pi / 2, 0, rot))
                k.box("sill", (1.1, 0.2, 0.12), (cx * 1.01, cy * 1.01, z - 0.96), m["stone"], bevel=0.01, rot=(0, 0, rot))
    # 八角形の胴と、ドーム屋根・頂部の飾り
    k.cyl("drum", 3.8, 1.6, (0, 0, hb + 0.8), m["stone"], verts=8, rot=(0, 0, math.pi / 8))
    k.cyl("cornice", 4.1, 0.3, (0, 0, hb + 1.7), m["stone"], verts=8, rot=(0, 0, math.pi / 8))
    k.sphere("dome", 3.7, (0, 0, hb + 1.8), m["slate"], scale=(1, 1, 1.35), segs=8, rings=12, rot=(0, 0, math.pi / 8))
    k.cyl("lantern", 0.7, 1.2, (0, 0, hb + 6.6), m["slate"], verts=8)
    k.cyl("lantern_cap", 0.85, 0.15, (0, 0, hb + 7.25), m["stone"], verts=8)
    k.cyl("finial", 0.12, 1.6, (0, 0, hb + 8.1), m["gold"], verts=8, r2=0.02)
    k.sphere("finial_ball", 0.22, (0, 0, hb + 7.5), m["gold"], segs=12, rings=8)
    # 屋根の明かり取りの小窓（ドームの4方向）
    for i in range(4):
        a = i * math.pi / 2
        k.box("dormer", (0.9, 0.9, 1.0), (math.sin(a) * 3.0, -math.cos(a) * 3.0, hb + 3.3), m["stone"], bevel=0.03, rot=(0, 0, a))
        k.box("dormer_win", (0.55, 0.92, 0.6), (math.sin(a) * 3.02, -math.cos(a) * 3.02, hb + 3.3), m["window"], bevel=0.0, rot=(0, 0, a))
    k.save("station_tower", OUT, 24.0, preview=PREVIEW)


# ---------------------------------------------------------------- 構内

def ticket_gate():
    """自動改札機（1台）。通路は +X 側。正面（-Y）から入る"""
    m = M()
    k.box("cabinet", (0.24, 1.6, 0.95), (0, 0, 0.475), m["gate_body"], bevel=0.03)
    k.box("top", (0.3, 1.64, 0.06), (0, 0, 0.98), m["gate_top"], bevel=0.015)
    k.box("ic_reader", (0.22, 0.24, 0.03), (0.02, -0.55, 1.02), m["ic_glow"], bevel=0.01, rot=(0.15, 0, 0))
    k.box("slot", (0.16, 0.1, 0.02), (0.0, -0.2, 1.015), m["black"], bevel=0.003)
    k.box("display", (0.03, 0.25, 0.12), (0.14, -0.72, 0.85), m["green_glow"], bevel=0.005)
    for y in (-0.15, 0.45):
        k.box("flap", (0.42, 0.04, 0.35), (0.33, y, 0.7), m["flap"], bevel=0.03)
    k.box("plinth", (0.26, 1.62, 0.06), (0, 0, 0.03), m["steel_dark"], bevel=0.005)
    k.save("ticket_gate", OUT, 1.1, preview=PREVIEW)


def kiosk(name, band, goods):
    """駅の売店（幅3m・奥行き1.8m・高さ2.7m）。goods = "drinks"（飲み物・雑誌）/ "bento"（駅弁のショーケース）"""
    m = M()
    w, d = 3.0, 1.8
    band_m = k.mat(name + "_band", band, 0.4)
    k.box("counter", (w, 0.6, 0.95), (0, -d / 2 + 0.3, 0.475), m["shelf"], bevel=0.02)
    k.box("counter_top", (w + 0.06, 0.66, 0.04), (0, -d / 2 + 0.3, 0.97), m["wood"], bevel=0.01, tex_scale=1.0)
    k.box("back", (w, 0.3, 2.4), (0, d / 2 - 0.15, 1.2), m["shelf"], bevel=0.02)
    for sx in (-1, 1):
        k.box("side", (0.08, d, 2.4), (sx * (w / 2 - 0.04), 0, 1.2), m["shelf"], bevel=0.01)
    k.box("roof", (w + 0.3, d + 0.4, 0.12), (0, -0.1, 2.46), m["steel"], bevel=0.02)
    k.box("band", (w + 0.32, 0.08, 0.42), (0, -d / 2 - 0.32, 2.3), band_m, bevel=0.01)
    cols = [(0.85, 0.2, 0.15), (0.15, 0.45, 0.85), (0.95, 0.75, 0.15), (0.2, 0.65, 0.3), (0.95, 0.95, 0.95), (0.55, 0.25, 0.6)]
    if goods == "drinks":
        # 奥の棚の飲み物と、カウンターの雑誌
        for row, z in enumerate((0.9, 1.35, 1.8)):
            k.box("shelf", (w - 0.2, 0.28, 0.03), (0, d / 2 - 0.3, z - 0.02), m["steel"], bevel=0.0)
            for i in range(18):
                x = -w / 2 + 0.22 + i * 0.15
                c = cols[(i // 3 + row) % len(cols)]
                k.cyl("bottle", 0.045, 0.26, (x, d / 2 - 0.3, z + 0.13), colored("bottle_%d" % ((i // 3 + row) % len(cols)), c, 0.3), verts=10)
        for i in range(8):
            x = -w / 2 + 0.3 + i * 0.34
            k.box("magazine", (0.26, 0.34, 0.015), (x, -d / 2 + 0.25, 1.0), colored("mag_%d" % (i % len(cols)), cols[i % len(cols)], 0.6), bevel=0.0, rot=(-0.3, 0, 0))
        # ガムやお菓子の小箱
        for i in range(10):
            k.box("snack", (0.12, 0.08, 0.16), (-w / 2 + 0.3 + i * 0.26, -d / 2 + 0.05, 1.08), colored("snack_%d" % (i % len(cols)), cols[(i + 2) % len(cols)], 0.5), bevel=0.005)
    else:
        # 駅弁のショーケース（ガラス）と、奥の棚に積んだ駅弁
        k.box("case_glass", (w - 0.2, 0.55, 0.4), (0, -d / 2 + 0.3, 1.19), m["glass"], bevel=0.01)
        for i in range(9):
            x = -w / 2 + 0.35 + i * 0.29
            c = cols[i % len(cols)]
            k.box("bento", (0.24, 0.18, 0.06), (x, -d / 2 + 0.25, 1.03), colored("wrap_%d" % (i % len(cols)), c, 0.6), bevel=0.008)
            k.box("bento_band", (0.06, 0.19, 0.065), (x, -d / 2 + 0.25, 1.03), m["paper"], bevel=0.0)
        for row, z in enumerate((0.9, 1.35, 1.8)):
            k.box("shelf", (w - 0.2, 0.28, 0.03), (0, d / 2 - 0.3, z - 0.02), m["wood"], bevel=0.0, tex_scale=1.0)
            for i in range(9):
                x = -w / 2 + 0.3 + i * 0.3
                for s in range(2 + (i + row) % 2):
                    c = cols[(i + row * 2) % len(cols)]
                    k.box("bento", (0.24, 0.18, 0.06), (x, d / 2 - 0.3, z + 0.03 + s * 0.065), colored("wrap_%d" % ((i + row * 2) % len(cols)), c, 0.6), bevel=0.008)
    k.save(name, OUT, 2.7, preview=PREVIEW)


def sales_wagon():
    """車内販売のワゴン（幅0.9m・奥行き0.5m）。ビール・お茶・コーヒー・お菓子を載せる"""
    m = M()
    k.box("body", (0.9, 0.5, 0.82), (0, 0, 0.5), m["red_paint"], bevel=0.025)
    k.box("trim", (0.92, 0.52, 0.04), (0, 0, 0.93), m["steel"], bevel=0.01)
    k.box("front_panel", (0.8, 0.02, 0.5), (0, -0.255, 0.5), m["shelf"], bevel=0.01)
    k.box("handle", (0.04, 0.5, 0.04), (-0.48, 0, 1.0), m["steel"], bevel=0.0)
    for sy in (-0.22, 0.22):
        k.box("handle_post", (0.04, 0.04, 0.12), (-0.48, sy, 0.95), m["steel"], bevel=0.0)
    for sx in (-0.38, 0.38):
        for sy in (-0.18, 0.18):
            k.cyl("caster", 0.045, 0.04, (sx, sy, 0.045), m["rubber"], verts=12, rot=(0, math.pi / 2, 0))
    # 天板の上: 缶ビール（金）の山・缶のお茶・コーヒーのポット・お菓子
    for i in range(4):
        for j in range(3):
            k.cyl("beer", 0.033, 0.12, (-0.3 + i * 0.075, -0.12 + j * 0.075, 1.01), m["can_gold"], verts=12)
    for i in range(3):
        k.cyl("beer_top", 0.033, 0.12, (-0.27 + i * 0.075, -0.05, 1.13), m["can_gold"], verts=12)
    for i in range(3):
        k.cyl("tea", 0.03, 0.11, (0.02 + i * 0.07, 0.15, 1.005), k.mat("tea_can", (0.2, 0.5, 0.25), 0.3, 0.6), verts=12)
    k.cyl("coffee_pot", 0.07, 0.2, (0.3, 0.12, 1.05), m["coffee"], verts=16, r2=0.055)
    k.box("snack_box", (0.22, 0.16, 0.08), (0.25, -0.12, 0.99), k.mat("snack_red", (0.9, 0.3, 0.15), 0.5), bevel=0.008)
    k.box("snack_box2", (0.18, 0.12, 0.06), (0.05, -0.14, 0.98), k.mat("snack_yellow", (0.95, 0.8, 0.25), 0.5), bevel=0.008)
    k.save("sales_wagon", OUT, 1.2, preview=PREVIEW)


def suitcase(name, color):
    """スーツケース（キャスター・伸ばした取っ手付き）"""
    m = M()
    body = k.mat(name + "_shell", color, 0.35)
    k.box("shell", (0.46, 0.27, 0.66), (0, 0, 0.39), body, bevel=0.05)
    for x in (-0.12, 0.0, 0.12):
        k.box("rib", (0.04, 0.285, 0.58), (x, 0, 0.39), body, bevel=0.015)
    k.box("zip", (0.47, 0.275, 0.015), (0, 0, 0.39), m["black"], bevel=0.0)
    for sx in (-0.18, 0.18):
        k.box("handle_rod", (0.025, 0.025, 0.32), (sx, 0.1, 0.86), m["steel"], bevel=0.0)
        for sy in (-0.09, 0.09):
            k.cyl("caster", 0.03, 0.03, (sx, sy, 0.03), m["rubber"], verts=10, rot=(0, math.pi / 2, 0))
    k.box("handle_bar", (0.4, 0.04, 0.04), (0, 0.1, 1.02), m["black"], bevel=0.01)
    k.box("tag", (0.06, 0.01, 0.09), (0.15, -0.14, 0.62), k.mat("tag_yellow", (0.95, 0.8, 0.2), 0.5), bevel=0.0)
    k.save(name, OUT, 1.1, preview=PREVIEW)


def ekiben_stack():
    """駅弁の箱の山（段ボールの台の上に積んだ包装済みの駅弁）"""
    m = M()
    k.box("crate", (0.62, 0.42, 0.3), (0, 0, 0.15), k.mat("cardboard", (0.66, 0.5, 0.32), 0.9), bevel=0.01)
    cols = [(0.85, 0.2, 0.15), (0.15, 0.4, 0.75), (0.95, 0.75, 0.15), (0.2, 0.55, 0.3)]
    for col in range(2):
        for s in range(5 - col):
            c = cols[(s + col) % len(cols)]
            k.box("bento", (0.26, 0.19, 0.065), (-0.14 + col * 0.28, 0.0, 0.335 + s * 0.068), colored("wrap_%d" % ((s + col) % len(cols)), c, 0.6), bevel=0.008)
            k.box("band", (0.07, 0.2, 0.07), (-0.14 + col * 0.28, 0.0, 0.335 + s * 0.068), m["paper"], bevel=0.0)
    k.save("ekiben_stack", OUT, 0.8, preview=PREVIEW)


def recycle_bin():
    """駅の分別ゴミ箱（3つの投入口）"""
    m = M()
    k.box("body", (1.1, 0.42, 0.95), (0, 0, 0.475), m["steel"], bevel=0.02)
    for i, c in enumerate([(0.15, 0.4, 0.8), (0.9, 0.55, 0.15), (0.2, 0.6, 0.3)]):
        x = -0.36 + i * 0.36
        k.box("lid", (0.33, 0.44, 0.04), (x, 0, 0.97), colored("bin_%d" % i, c, 0.4), bevel=0.01)
        k.box("mouth", (0.18, 0.05, 0.08), (x, -0.2, 0.87), m["black"], bevel=0.01)
        k.box("label", (0.28, 0.01, 0.12), (x, -0.215, 0.7), colored("bin_%d" % i, c, 0.4), bevel=0.0)
    k.save("recycle_bin", OUT, 1.0, preview=PREVIEW)


def platform_bench():
    """ホームのベンチ（青い樹脂の座席が3つ並ぶ）"""
    m = M()
    k.box("beam", (1.8, 0.08, 0.06), (0, 0.05, 0.38), m["steel"], bevel=0.005)
    for sx in (-0.75, 0.75):
        k.box("leg", (0.06, 0.4, 0.04), (sx, 0.05, 0.02), m["steel"], bevel=0.005)
        k.box("post", (0.06, 0.06, 0.38), (sx, 0.05, 0.2), m["steel"], bevel=0.005)
    for i in range(3):
        x = -0.58 + i * 0.58
        k.box("seat", (0.48, 0.44, 0.05), (x, 0.0, 0.45), m["plastic_blue"], bevel=0.02)
        k.box("backrest", (0.48, 0.05, 0.42), (x, 0.22, 0.72), m["plastic_blue"], bevel=0.02, rot=(-0.12, 0, 0))
    k.save("platform_bench", OUT, 1.0, preview=PREVIEW)


JOBS = [
    ("shinkansen_head", lambda: train_car("shinkansen_head", True)), ("shinkansen_car", lambda: train_car("shinkansen_car", False)),
    ("station_tower", station_tower), ("ticket_gate", ticket_gate),
    ("kiosk", lambda: kiosk("kiosk", (0.1, 0.45, 0.25), "drinks")), ("ekiben_shop", lambda: kiosk("ekiben_shop", (0.55, 0.1, 0.08), "bento")),
    ("sales_wagon", sales_wagon), ("suitcase_red", lambda: suitcase("suitcase_red", (0.7, 0.1, 0.08))),
    ("suitcase_navy", lambda: suitcase("suitcase_navy", (0.08, 0.12, 0.3))), ("suitcase_silver", lambda: suitcase("suitcase_silver", (0.7, 0.71, 0.72))),
    ("ekiben_stack", ekiben_stack), ("recycle_bin", recycle_bin), ("platform_bench", platform_bench),
]
for job_name, fn in JOBS:
    if ONLY and job_name not in ONLY:
        continue
    k.reset()
    fn()
