"""ステージ10「窓際王の会議室」（都内某社のロビー・役員フロア・窓際会議室）の大道具。
本社ビル（office_props.py）と見分けがつくよう、濃い木（ウォールナット）・金の縁・赤い革で格式高くまとめる。

正面は -Y、上は +Z、足元の中心が原点。1回の実行で全部を書き出す。
blender --background --python okayaman_props.py -- --out <dir> [--no-preview] [--only chandelier,exec_chair]

※ おかやまんの画面の写真（02_CHARACTERS/Okayaman.jpg）はCMYKのJPEGでGodotが読めないため、
  同じフォルダに sRGB へ変換した okayaman_photo_srgb.png を置いている（作り直すとき）:
  sips -s format png -m "/System/Library/ColorSync/Profiles/sRGB Profile.icc" --resampleWidth 1024 \
       02_CHARACTERS/Okayaman.jpg --out 04_GAME_ASSETS/models3d/blender/okayaman/okayaman_photo_srgb.png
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
random.seed(10)


def M():
    return dict(
        walnut=k.tex_mat("walnut", "wood_floor", tint=(0.36, 0.2, 0.11)),
        walnut_dark=k.tex_mat("walnut_dark", "wood_floor", tint=(0.2, 0.11, 0.06)),
        marble=k.tex_mat("marble_white", "marble_tiles", tint=(1.0, 0.98, 0.95)),
        marble_flat=k.mat("marble_flat", (0.88, 0.86, 0.82), 0.18),
        gold=k.mat("gold", (0.95, 0.7, 0.28), 0.22, 1.0),
        gold_dull=k.mat("gold_dull", (0.78, 0.58, 0.26), 0.4, 1.0),
        chrome=k.mat("chrome", (0.85, 0.86, 0.88), 0.12, 1.0),
        leather=k.mat("leather_oxblood", (0.15, 0.022, 0.018), 0.4),
        leather_black=k.mat("leather_black", (0.05, 0.045, 0.045), 0.4),
        velvet=k.mat("velvet_red", (0.42, 0.03, 0.04), 0.9),
        black=k.mat("black_glossy", (0.03, 0.03, 0.035), 0.25),
        crystal=k.mat("crystal", (0.95, 0.96, 1.0), 0.05, emit=(1.0, 0.93, 0.8), emit_strength=1.6),
        bulb=k.mat("bulb_warm", (1.0, 0.9, 0.7), 0.3, emit=(1.0, 0.82, 0.55), emit_strength=6.0),
        porcelain=k.mat("porcelain", (0.93, 0.93, 0.95), 0.18),
        indigo=k.mat("indigo", (0.08, 0.14, 0.42), 0.25),
        leaf=k.mat("leaf_dark", (0.08, 0.28, 0.1), 0.55),
        branch=k.mat("branch", (0.22, 0.14, 0.08), 0.8),
        blossom=k.mat("blossom", (0.98, 0.72, 0.8), 0.6),
        blossom_red=k.mat("blossom_red", (0.85, 0.12, 0.1), 0.55),
        blossom_yel=k.mat("blossom_yel", (0.98, 0.82, 0.2), 0.55),
        paper=k.mat("paper_white", (0.92, 0.91, 0.88), 0.7),
        label=k.mat("label_navy", (0.1, 0.14, 0.3), 0.6),
        glass=k.mat("glass", (0.8, 0.9, 0.95), 0.05, alpha=0.25),
        soil=k.mat("soil", (0.12, 0.08, 0.06), 0.95),
        pot_dark=k.mat("pot_dark", (0.12, 0.1, 0.09), 0.35),
        steel=k.mat("steel_dark", (0.3, 0.31, 0.33), 0.35, 1.0),
        step_metal=k.mat("step_metal", (0.55, 0.56, 0.58), 0.45, 1.0),
    )


# ---------------------------------------------------------------- ロビー

def chandelier():
    """吹き抜けに吊るシャンデリア（金の輪が3段・水晶の雫・ろうそく型の電球）。原点は最下部、上端に吊り鎖"""
    m = M()
    k.cyl("chain", 0.015, 1.2, (0, 0, 2.4), m["gold"], verts=8)
    k.cyl("canopy", 0.18, 0.08, (0, 0, 3.0), m["gold"], verts=24)
    k.cyl("stem", 0.05, 1.4, (0, 0, 1.1), m["gold"], verts=12)
    k.sphere("bowl", 0.22, (0, 0, 0.32), m["gold"], scale=(1, 1, 0.7))
    k.sphere("drop_bottom", 0.09, (0, 0, 0.08), m["crystal"], scale=(1, 1, 1.6), segs=12, rings=8)
    for tier, (r, z, n) in enumerate(((0.95, 0.55, 12), (0.68, 1.0, 9), (0.4, 1.4, 6))):
        k.torus("ring", r, 0.025, (0, 0, z), m["gold"], major=48, minor=8)
        for i in range(n):
            a = i / n * math.tau + tier * 0.3
            x, y = math.cos(a) * r, math.sin(a) * r
            # 腕と、ろうそく型の電球
            k.cyl("arm", 0.012, r, (x * 0.5, y * 0.5, z - 0.04), m["gold"], verts=6, rot=(0, math.pi / 2, a))
            k.cyl("cup", 0.04, 0.05, (x, y, z + 0.04), m["gold"], verts=10)
            k.cyl("candle", 0.018, 0.12, (x, y, z + 0.12), m["porcelain"], verts=8)
            k.sphere("flame", 0.03, (x, y, z + 0.21), m["bulb"], scale=(1, 1, 1.5), segs=8, rings=6)
            # 水晶の雫（輪から垂れる）
            for j in range(2):
                b = a + (j + 0.5) / n * math.tau * 0.5
                k.sphere("drop", 0.035, (math.cos(b) * r, math.sin(b) * r, z - 0.12 - j * 0.07), m["crystal"], scale=(1, 1, 1.7), segs=8, rings=6)
    k.save("chandelier", OUT, 3.0, preview=PREVIEW)


def reception_desk():
    """受付カウンター（ウォールナットの正面に金の帯・大理石の天板・カウンターの内側にモニター）。正面（来客側）が -Y"""
    m = M()
    w = 6.0
    k.box("front", (w, 0.9, 1.1), (0, 0, 0.55), m["walnut_dark"], bevel=0.02, tex_scale=1.2)
    for z in (0.15, 0.95):
        k.box("gold_band", (w + 0.02, 0.92, 0.04), (0, 0, z), m["gold"], bevel=0.006)
    # 正面の縦の溝（パネル割り）
    for i in range(9):
        x = -w / 2 + 0.6 + i * (w - 1.2) / 8
        k.box("panel_line", (0.03, 0.02, 0.6), (x, -0.455, 0.55), m["gold_dull"], bevel=0.0)
    k.box("top", (w + 0.2, 1.1, 0.07), (0, 0.02, 1.14), m["marble"], bevel=0.02, tex_scale=1.0)
    k.box("inner_desk", (w - 0.4, 0.6, 0.05), (0, 0.7, 0.76), m["walnut"], bevel=0.01, tex_scale=1.0)
    for x in (-1.6, 1.6):
        k.box("monitor", (0.55, 0.04, 0.34), (x, 0.75, 1.2), m["black"], bevel=0.01)
        k.box("monitor_stand", (0.06, 0.06, 0.24), (x, 0.8, 0.9), m["chrome"], bevel=0.005)
    # 卓上の花（白い器）と呼び鈴
    k.cyl("vase", 0.1, 0.22, (2.4, -0.05, 1.29), m["porcelain"], verts=20, r2=0.07)
    for i in range(7):
        a = i / 7 * math.tau
        k.sphere("flower", 0.06, (2.4 + math.cos(a) * 0.07, -0.05 + math.sin(a) * 0.07, 1.46 + random.uniform(0, 0.08)),
                 m["blossom"] if i % 2 else m["porcelain"], segs=8, rings=6)
    k.cyl("bell_base", 0.05, 0.02, (-2.3, -0.2, 1.185), m["gold"], verts=16)
    k.sphere("bell", 0.045, (-2.3, -0.2, 1.2), m["gold"], scale=(1, 1, 0.8), segs=12, rings=8)
    k.save("reception_desk", OUT, 1.6, preview=PREVIEW)


def escalator():
    """吹き抜けの中2階へ上がるエスカレーター（両側にガラスの手すり・金属の段）。+Y へ上る。長さ 9.6m・高さ 5.4m"""
    m = M()
    run, rise, w = 9.6, 5.4, 1.4
    flat = 1.2
    slope = math.atan2(rise, run - flat * 2)
    # 側板（斜めの箱）と下・上の水平部分
    for sx in (-w / 2 - 0.08, w / 2 + 0.08):
        k.box("side_low", (0.16, flat, 1.0), (sx, -run / 2 + flat / 2, 0.5), m["steel"], bevel=0.02)
        k.box("side_high", (0.16, flat, 1.0), (sx, run / 2 - flat / 2, rise + 0.5 - 0.5), m["steel"], bevel=0.02)
        L = math.hypot(run - flat * 2, rise)
        k.box("side_slope", (0.16, L, 1.0), (sx, 0, rise / 2 + 0.0), m["steel"], bevel=0.02, rot=(slope, 0, 0))
        # ガラスの手すりと黒いベルト
        k.box("glass", (0.03, L, 0.9), (sx, 0, rise / 2 + 0.95), m["glass"], bevel=0.0, rot=(slope, 0, 0))
        k.box("belt", (0.1, L, 0.06), (sx, 0, rise / 2 + 1.42), m["leather_black"], bevel=0.02, rot=(slope, 0, 0))
    # 段
    n = 22
    for i in range(n):
        t = (i + 0.5) / n
        y = -run / 2 + flat + t * (run - flat * 2)
        z = t * rise
        k.box("step", (w, (run - flat * 2) / n + 0.02, 0.06), (0, y, z), m["step_metal"], bevel=0.005)
        k.box("riser", (w, 0.02, rise / n), (0, y - (run - flat * 2) / n / 2, z - rise / n / 2), m["steel"], bevel=0.0)
    k.box("floor_low", (w, flat, 0.06), (0, -run / 2 + flat / 2, 0.03), m["step_metal"], bevel=0.005)
    k.box("floor_high", (w, flat, 0.06), (0, run / 2 - flat / 2, rise), m["step_metal"], bevel=0.005)
    # 下の部分の機械室（段の下をふさぐ）
    k.box("under", (w + 0.32, run - flat * 2, 0.2), (0, 0, rise / 2 - 0.55), m["steel"], bevel=0.02, rot=(slope, 0, 0))
    k.save("escalator", OUT, 5.4, preview=PREVIEW)


def leather_sofa():
    """革張りのチェスターフィールド・ソファ（濃い赤の革・金の鋲・猫脚）。正面 -Y"""
    m = M()
    w = 2.3
    f = m["leather"]
    k.box("base", (w, 0.9, 0.3), (0, 0, 0.3), f, bevel=0.05)
    k.box("seat", (w - 0.36, 0.72, 0.16), (0, -0.04, 0.52), f, bevel=0.06)
    k.box("back", (w, 0.22, 0.48), (0, 0.34, 0.68), f, bevel=0.08)
    for sx in (-w / 2 + 0.1, w / 2 - 0.1):
        k.cyl("arm_roll", 0.13, 0.9, (sx, 0, 0.66), f, verts=20, rot=(math.pi / 2, 0, 0))
        k.box("arm", (0.2, 0.9, 0.36), (sx, 0, 0.42), f, bevel=0.05)
    # 背もたれのボタン留め
    for i in range(7):
        for j in range(2):
            k.sphere("tuft", 0.018, (-w / 2 + 0.35 + i * (w - 0.7) / 6, 0.225, 0.62 + j * 0.16), m["leather_black"], segs=6, rings=4)
    for i in range(18):
        k.sphere("stud", 0.012, (-w / 2 + 0.05 + i * (w - 0.1) / 17, -0.455, 0.42), m["gold"], segs=6, rings=4)
    for sx in (-w / 2 + 0.12, w / 2 - 0.12):
        for sy in (-0.35, 0.35):
            k.cyl("leg", 0.035, 0.15, (sx, sy, 0.075), m["walnut_dark"], verts=10, r2=0.025)
    k.save("leather_sofa", OUT, 1.0, preview=PREVIEW)


def stanchion():
    """金のポール2本と赤いロープ（行列整理のパーテーション）。殴ると飛ぶ。幅 1.6m"""
    m = M()
    for x in (-0.8, 0.8):
        k.cyl("base", 0.16, 0.04, (x, 0, 0.02), m["gold"], verts=24)
        k.cyl("pole", 0.025, 0.92, (x, 0, 0.5), m["gold"], verts=12)
        k.sphere("knob", 0.05, (x, 0, 0.98), m["gold"], segs=12, rings=8)
    # たるんだロープ（短い円柱をつなぐ）
    n = 12
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        x0, x1 = -0.75 + t0 * 1.5, -0.75 + t1 * 1.5
        z0 = 0.9 - math.sin(t0 * math.pi) * 0.18
        z1 = 0.9 - math.sin(t1 * math.pi) * 0.18
        L = math.hypot(x1 - x0, z1 - z0)
        a = math.atan2(z1 - z0, x1 - x0)
        k.cyl("rope", 0.022, L + 0.01, ((x0 + x1) / 2, 0, (z0 + z1) / 2), m["velvet"], verts=8, rot=(0, math.pi / 2 - a, 0))
    k.save("stanchion", OUT, 1.0, preview=PREVIEW)


def guide_stand():
    """案内のスタンド（金の支柱に黒い板。文字はゲーム側で貼る）。殴ると飛ぶ。板の表が -Y"""
    m = M()
    k.cyl("base", 0.2, 0.04, (0, 0, 0.02), m["gold"], verts=24)
    k.cyl("pole", 0.025, 1.1, (0, 0, 0.57), m["gold"], verts=12)
    k.box("board", (0.6, 0.03, 0.8), (0, 0, 1.4), m["black"], bevel=0.01, rot=(math.radians(-12), 0, 0))
    k.box("frame", (0.64, 0.025, 0.84), (0, 0.012, 1.4), m["gold"], bevel=0.008, rot=(math.radians(-12), 0, 0))
    k.save("guide_stand", OUT, 1.8, preview=PREVIEW)


def lobby_planter():
    """大きな黒い陶器の鉢と、葉の大きな観葉植物（モンステラ風）。殴ると飛ぶ"""
    m = M()
    k.cyl("pot", 0.34, 0.75, (0, 0, 0.375), m["pot_dark"], verts=28, r2=0.4)
    k.torus("rim", 0.4, 0.025, (0, 0, 0.75), m["gold"], major=32)
    k.cyl("soil", 0.38, 0.03, (0, 0, 0.74), m["soil"], verts=24)
    for i in range(11):
        a = i / 11 * math.tau + random.uniform(-0.2, 0.2)
        h = random.uniform(0.9, 1.7)
        lean = random.uniform(0.25, 0.5)
        x, y = math.cos(a) * lean * 0.6, math.sin(a) * lean * 0.6
        k.cyl("stalk", 0.015, h, (x * 0.5, y * 0.5, 0.75 + h / 2), m["leaf"], verts=6, rot=(-math.sin(a) * lean, math.cos(a) * lean, 0))
        k.sphere("leaf", 0.26, (x, y, 0.75 + h), m["leaf"], scale=(1.3, 0.9, 0.12), segs=12, rings=6,
                 rot=(random.uniform(-0.4, 0.4), random.uniform(0.3, 0.7), a))
    k.save("lobby_planter", OUT, 2.5, preview=PREVIEW)


# ---------------------------------------------------------------- 役員フロアの廊下

def ikebana_vase():
    """生け花（白磁に藍の帯の壺・枝ものと赤黄の花）。殴ると飛ぶ"""
    m = M()
    k.cyl("stand", 0.24, 0.5, (0, 0, 0.25), m["walnut_dark"], verts=6, tex_scale=0.6)
    k.box("stand_top", (0.5, 0.5, 0.03), (0, 0, 0.515), m["gold_dull"], bevel=0.005)
    k.sphere("vase_body", 0.17, (0, 0, 0.7), m["porcelain"], scale=(1, 1, 1.1), segs=24, rings=12)
    k.cyl("vase_neck", 0.07, 0.2, (0, 0, 0.92), m["porcelain"], verts=20, r2=0.09)
    k.torus("band", 0.165, 0.018, (0, 0, 0.72), m["indigo"], major=32)
    k.torus("band2", 0.12, 0.012, (0, 0, 0.58), m["indigo"], major=32)
    for i in range(5):
        a = i / 5 * math.tau + 0.4
        h = random.uniform(0.6, 1.1)
        lean = random.uniform(0.2, 0.55)
        k.cyl("branch", 0.01, h, (math.cos(a) * h * lean * 0.25, math.sin(a) * h * lean * 0.25, 1.0 + h * 0.48), m["branch"], verts=6,
              rot=(-math.sin(a) * lean, math.cos(a) * lean, 0))
        tip = (math.cos(a) * h * lean * 0.5, math.sin(a) * h * lean * 0.5, 1.0 + h * 0.95)
        for j in range(4):
            k.sphere("blossom", 0.04, (tip[0] * (0.6 + j * 0.13), tip[1] * (0.6 + j * 0.13), 1.0 + (tip[2] - 1.0) * (0.6 + j * 0.13)),
                     m["blossom"], segs=8, rings=6)
    for i in range(6):
        a = i / 6 * math.tau
        k.sphere("flower", 0.06, (math.cos(a) * 0.12, math.sin(a) * 0.12, 1.08 + (i % 2) * 0.06),
                 m["blossom_red"] if i % 2 else m["blossom_yel"], scale=(1, 1, 0.6), segs=10, rings=6)
        k.sphere("leaf", 0.08, (math.cos(a + 0.5) * 0.16, math.sin(a + 0.5) * 0.16, 1.02), m["leaf"], scale=(1.6, 0.6, 0.15), segs=8, rings=4,
                 rot=(0, 0.4, a + 0.5))
    k.save("ikebana_vase", OUT, 2.0, preview=PREVIEW)


def bust_pedestal():
    """胸像の台（大理石の柱）と、抽象的な金の胸像（卵形の頭と肩。顔は彫らない）"""
    m = M()
    k.box("plinth", (0.6, 0.6, 0.12), (0, 0, 0.06), m["marble_flat"], bevel=0.02)
    k.box("shaft", (0.44, 0.44, 0.9), (0, 0, 0.57), m["marble"], bevel=0.02, tex_scale=0.8)
    k.box("cap", (0.56, 0.56, 0.08), (0, 0, 1.06), m["marble_flat"], bevel=0.02)
    k.box("gold_line", (0.46, 0.46, 0.03), (0, 0, 0.95), m["gold"], bevel=0.005)
    k.cyl("bust_base", 0.12, 0.12, (0, 0, 1.16), m["walnut_dark"], verts=20)
    k.sphere("shoulders", 0.22, (0, 0, 1.32), m["gold"], scale=(1.25, 0.6, 0.55), segs=24, rings=12)
    k.cyl("neck", 0.06, 0.14, (0, 0, 1.48), m["gold"], verts=16)
    k.sphere("head", 0.12, (0, 0, 1.64), m["gold"], scale=(0.85, 0.95, 1.2), segs=24, rings=14)
    k.save("bust_pedestal", OUT, 1.8, preview=PREVIEW)


def exec_desk():
    """役員室の机（ウォールナットの両袖机・金の取っ手・卓上ランプ）。座る側が +Y"""
    m = M()
    k.box("top", (2.0, 0.95, 0.06), (0, 0, 0.75), m["walnut"], bevel=0.015, tex_scale=1.0)
    k.box("top_leather", (1.2, 0.5, 0.005), (0, 0.1, 0.783), m["leather"], bevel=0.0)
    for sx in (-0.75, 0.75):
        k.box("pedestal", (0.5, 0.85, 0.72), (sx, 0, 0.36), m["walnut_dark"], bevel=0.01, tex_scale=1.0)
        for z in (0.2, 0.45, 0.62):
            k.box("handle", (0.12, 0.02, 0.02), (sx, 0.43, z), m["gold"], bevel=0.004)
    k.box("modesty", (1.0, 0.04, 0.5), (0, -0.4, 0.45), m["walnut_dark"], bevel=0.01, tex_scale=1.0)
    k.cyl("lamp_base", 0.07, 0.03, (0.75, -0.2, 0.795), m["gold"], verts=16)
    k.cyl("lamp_pole", 0.012, 0.35, (0.75, -0.2, 0.97), m["gold"], verts=8)
    k.box("lamp_shade", (0.32, 0.12, 0.08), (0.75, -0.13, 1.15), k.mat("green_shade", (0.05, 0.3, 0.15), 0.3), bevel=0.02)
    k.box("papers", (0.3, 0.22, 0.02), (-0.5, 0.05, 0.79), m["paper"], bevel=0.0)
    k.save("exec_desk", OUT, 1.2, preview=PREVIEW)


# ---------------------------------------------------------------- 窓際会議室

def conference_table():
    """長い会議テーブル（ウォールナット・金の縁取り・中央に黒い革のライン・2本の台座脚）。長さ 9m・幅 2.2m。長手が Y"""
    m = M()
    L, W = 9.0, 2.2
    k.box("top", (W, L, 0.08), (0, 0, 0.74), m["walnut"], bevel=0.02, tex_scale=1.5)
    k.box("edge", (W + 0.04, L + 0.04, 0.025), (0, 0, 0.7), m["gold"], bevel=0.008)
    k.box("inlay", (0.5, L - 1.0, 0.004), (0, 0, 0.782), m["leather_black"], bevel=0.0)
    for y in (-L / 2 + 0.25, L / 2 - 0.25):
        k.box("inlay_end", (0.5, 0.04, 0.005), (0, y + (0.25 if y < 0 else -0.25), 0.783), m["gold"], bevel=0.0)
    for y in (-L * 0.3, L * 0.3):
        k.box("pedestal", (0.9, 1.6, 0.68), (0, y, 0.36), m["walnut_dark"], bevel=0.03, tex_scale=1.0)
        k.box("plinth", (1.1, 1.8, 0.06), (0, y, 0.03), m["gold_dull"], bevel=0.01)
    # 卓上: 水差しとグラス、マイク
    for y in (-2.6, 0.0, 2.6):
        k.cyl("pitcher", 0.06, 0.24, (0, y, 0.9), m["glass"], verts=16)
        k.box("coaster", (0.16, 0.16, 0.01), (0, y, 0.785), m["gold_dull"], bevel=0.0)
    for i in range(6):
        y = -3.4 + i * 1.36
        for sx in (-0.75, 0.75):
            k.cyl("mic_base", 0.04, 0.02, (sx, y, 0.79), m["black"], verts=12)
            k.cyl("mic", 0.006, 0.3, (sx * 0.85, y, 0.92), m["black"], verts=6, rot=(0, -0.5 * math.copysign(1, sx), 0))
            k.box("folder", (0.24, 0.32, 0.015), (sx * 1.1, y + 0.3, 0.788), m["label"], bevel=0.0)
    k.save("conference_table", OUT, 1.0, elev=35, preview=PREVIEW)


def exec_chair():
    """役員会議用のハイバックチェア（赤い革・金の鋲・5本脚）。正面（座る人が向く側）が -Y"""
    m = M()
    f = m["leather"]
    k.box("seat", (0.58, 0.56, 0.12), (0, 0, 0.45), f, bevel=0.04)
    k.box("back", (0.58, 0.12, 0.85), (0, 0.3, 0.98), f, bevel=0.05, rot=(math.radians(-8), 0, 0))
    k.box("back_top", (0.6, 0.14, 0.1), (0, 0.35, 1.42), f, bevel=0.05)
    for i in range(3):
        for j in range(3):
            k.sphere("tuft", 0.015, (-0.17 + i * 0.17, 0.235 + j * 0.02, 0.8 + j * 0.2), m["leather_black"], segs=6, rings=4)
    for sx in (-0.33, 0.33):
        k.box("arm", (0.08, 0.48, 0.05), (sx, 0.02, 0.67), m["walnut_dark"], bevel=0.015)
        k.box("arm_post", (0.04, 0.04, 0.16), (sx, 0.12, 0.57), m["gold"], bevel=0.005)
    k.cyl("column", 0.04, 0.28, (0, 0, 0.25), m["chrome"], verts=12)
    for i in range(5):
        a = i / 5 * math.tau
        k.box("leg", (0.32, 0.05, 0.04), (math.cos(a) * 0.16, math.sin(a) * 0.16, 0.1), m["gold"], bevel=0.01, rot=(0, 0, a))
        k.sphere("caster", 0.035, (math.cos(a) * 0.31, math.sin(a) * 0.31, 0.04), m["black"], segs=8, rings=6)
    k.save("exec_chair", OUT, 1.5, preview=PREVIEW)


def credenza():
    """壁際の飾り棚（ウォールナットの低い棚・金の取っ手・上に大理石の天板）。正面 -Y"""
    m = M()
    k.box("body", (2.4, 0.5, 0.8), (0, 0, 0.42), m["walnut_dark"], bevel=0.015, tex_scale=1.0)
    k.box("top", (2.5, 0.56, 0.04), (0, 0, 0.84), m["marble"], bevel=0.01, tex_scale=0.8)
    for i in range(4):
        x = -0.9 + i * 0.6
        k.box("door", (0.56, 0.02, 0.66), (x, -0.255, 0.43), m["walnut"], bevel=0.008, tex_scale=0.8)
        k.cyl("knob", 0.015, 0.03, (x + (0.2 if i % 2 == 0 else -0.2), -0.275, 0.5), m["gold"], verts=10, rot=(math.pi / 2, 0, 0))
    for x in (-1.1, 1.1):
        k.cyl("foot", 0.03, 0.04, (x, 0, 0.02), m["gold"], verts=10)
    k.save("credenza", OUT, 0.9, preview=PREVIEW)


def document_box():
    """書類の保存箱（白い箱にふた・紺のラベル）。殴ると飛ぶ"""
    m = M()
    k.box("box", (0.42, 0.32, 0.28), (0, 0, 0.14), m["paper"], bevel=0.01)
    k.box("lid", (0.44, 0.34, 0.06), (0, 0, 0.29), m["paper"], bevel=0.01)
    k.box("label", (0.2, 0.005, 0.08), (0, -0.162, 0.15), m["label"], bevel=0.0)
    k.box("handle_hole", (0.1, 0.005, 0.03), (0, -0.162, 0.23), k.mat("hole", (0.25, 0.25, 0.25), 0.8), bevel=0.0)
    k.save("document_box", OUT, 0.4, preview=PREVIEW)


for fn in (chandelier, reception_desk, escalator, leather_sofa, stanchion, guide_stand, lobby_planter, ikebana_vase,
           bust_pedestal, exec_desk, conference_table, exec_chair, credenza, document_box):
    if ONLY and fn.__name__ not in ONLY:
        continue
    k.reset()
    fn()
