"""博士の研究所ステージ（研究所の正門・実験室・格納庫）の大道具。
白とガラスの近未来的な研究所に、青い差し色。テクスチャは使わず単色の材質だけで作る（textures/ を増やさない）。
Godot は glTF の透過（transmission）に対応しないので、フラスコのガラスも不透明の淡い水色で表す。

- lab_bench: 実験台（白いキャビネット・黒い天板・試薬棚と薬瓶・フラスコ）3.0m 幅
- lab_stool: 実験室の丸椅子（殴ると飛ぶ）
- flask_crate: フラスコの入った青い樹脂の箱（殴ると飛ぶ）
- tool_cart: 工具カート（3段・キャスター付き。殴ると飛ぶ）
- guard_booth: 守衛所（白い箱に青い帯、ガラス窓、張り出した屋根）
- charging_cradle: メカそば屋の充電台（丸い台座・2本の支柱と固定アーム・青く光る輪）
- beer_server: 格納庫のビールサーバ（ステンレスのカウンター・注ぎ口3本・樽）
- catwalk: 整備用の黄色いキャットウォーク（長さ6m・床の高さ3.4m・手すりと脚）
- catwalk_stairs: キャットウォークへ上がる黄色い階段

正面は -Y、上は +Z、足元の中心が原点。
blender --background --python lab_props.py -- --out ../models3d/blender/lab [--only beer_server] [--no-preview]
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
random.seed(7)


def M():
    return dict(
        white=k.mat("lab_white", (0.92, 0.93, 0.94), 0.35),
        offwhite=k.mat("lab_offwhite", (0.82, 0.84, 0.86), 0.5),
        black_top=k.mat("epoxy_black", (0.04, 0.045, 0.05), 0.25),
        blue=k.mat("lab_blue", (0.08, 0.35, 0.85), 0.35),
        blue_dark=k.mat("lab_blue_dark", (0.05, 0.14, 0.35), 0.4),
        steel=k.mat("steel", (0.65, 0.66, 0.68), 0.3, 1.0),
        chrome=k.mat("chrome", (0.86, 0.87, 0.9), 0.1, 1.0),
        gray=k.mat("lab_gray", (0.3, 0.32, 0.35), 0.5, 0.3),
        rubber=k.mat("rubber", (0.04, 0.04, 0.045), 0.8),
        glass=k.mat("flask_glass", (0.72, 0.88, 0.95), 0.05, 0.1),
        liquid_b=k.mat("liquid_blue", (0.1, 0.55, 1.0), 0.1, emit=(0.1, 0.5, 1.0), emit_strength=0.8),
        liquid_g=k.mat("liquid_green", (0.2, 0.9, 0.4), 0.1, emit=(0.2, 0.9, 0.4), emit_strength=0.6),
        liquid_a=k.mat("liquid_amber", (0.95, 0.6, 0.1), 0.1, emit=(1.0, 0.6, 0.1), emit_strength=0.5),
        glow_blue=k.mat("glow_blue", (0.3, 0.75, 1.0), 0.3, emit=(0.25, 0.7, 1.0), emit_strength=5.0),
        yellow=k.mat("safety_yellow", (0.95, 0.72, 0.05), 0.45, 0.2),
        hazard_black=k.mat("hazard_black", (0.06, 0.06, 0.06), 0.6),
        window=k.mat("booth_window", (0.2, 0.32, 0.42), 0.05, 0.6),
        screen=k.mat("screen", (0.25, 0.5, 0.9), 0.2, emit=(0.3, 0.6, 1.0), emit_strength=1.6),
        red=k.mat("tool_red", (0.75, 0.08, 0.06), 0.4, 0.2),
        foam=k.mat("beer_foam", (0.98, 0.96, 0.9), 0.6),
        beer=k.mat("beer_amber", (0.85, 0.5, 0.08), 0.15, emit=(1.0, 0.6, 0.1), emit_strength=0.3),
    )


# ---------------------------------------------------------------- 実験室

def flask(m, x, y, z, liquid, r=0.07):
    """三角フラスコ（底の広い円すい＋首）"""
    k.cyl("flask_body", r, r * 1.7, (x, y, z + r * 0.85), m["glass"], verts=16, r2=r * 0.3)
    k.cyl("flask_liquid", r * 0.92, r * 0.7, (x, y, z + r * 0.36), m[liquid], verts=16, r2=r * 0.7)
    k.cyl("flask_neck", r * 0.28, r * 0.8, (x, y, z + r * 2.0), m["glass"], verts=12)


def lab_bench():
    m = M()
    W, D = 3.0, 0.9
    # キャビネット（白・扉の継ぎ目と青い取っ手）
    k.box("cabinet", (W - 0.06, D - 0.08, 0.82), (0, 0.02, 0.41), m["white"], bevel=0.015)
    k.box("kick", (W - 0.1, D - 0.2, 0.08), (0, 0.06, 0.04), m["gray"], bevel=0.0)
    n = 4
    for i in range(n):
        x = -W / 2 + W / n * (i + 0.5)
        k.box("door_seam", (0.01, 0.01, 0.66), (x - W / n * 0.5 + 0.03, -D / 2 + 0.035, 0.46), m["offwhite"], bevel=0.0)
        k.box("handle", (0.18, 0.025, 0.025), (x, -D / 2 + 0.03, 0.74), m["blue"], bevel=0.005)
    # 天板（黒いエポキシ）
    k.box("top", (W, D, 0.04), (0, 0, 0.84), m["black_top"], bevel=0.008)
    # 試薬棚（奥に2段の棚と支柱）
    for sx in (-W / 2 + 0.05, 0.0, W / 2 - 0.05):
        k.box("shelf_post", (0.04, 0.04, 0.8), (sx, D / 2 - 0.12, 1.26), m["steel"], bevel=0.004)
    for sz in (1.22, 1.6):
        k.box("shelf", (W - 0.04, 0.24, 0.025), (0, D / 2 - 0.15, sz), m["white"], bevel=0.005)
        k.box("shelf_edge", (W - 0.04, 0.01, 0.03), (0, D / 2 - 0.27, sz + 0.01), m["blue"], bevel=0.0)
        for i in range(11):
            x = -W / 2 + 0.2 + i * 0.26 + random.uniform(-0.04, 0.04)
            liq = random.choice(["liquid_b", "liquid_g", "liquid_a", "glass"])
            h = random.uniform(0.12, 0.22)
            k.cyl("reagent", 0.04, h, (x, D / 2 - 0.15, sz + 0.0125 + h / 2), m[liq], verts=12)
            k.cyl("reagent_cap", 0.03, 0.025, (x, D / 2 - 0.15, sz + 0.0125 + h + 0.012), m["blue_dark"], verts=10)
    # 天板の上: フラスコ・ビーカー・試験管立て
    for x, liq in ((-1.1, "liquid_b"), (-0.85, "liquid_g"), (0.55, "liquid_a"), (1.15, "liquid_b")):
        flask(m, x, -0.05, 0.86, liq)
    k.box("tube_rack", (0.34, 0.12, 0.08), (-0.2, 0.0, 0.9), m["white"], bevel=0.005)
    for i in range(6):
        k.cyl("tube", 0.012, 0.16, (-0.35 + i * 0.06, 0.0, 0.98), m[["liquid_b", "liquid_g", "liquid_a"][i % 3]], verts=8)
    # 流し（右端）と蛇口
    k.box("sink", (0.42, 0.36, 0.02), (1.15, 0.05, 0.865), m["steel"], bevel=0.005)
    k.cyl("faucet", 0.015, 0.3, (1.15, 0.27, 1.0), m["chrome"], verts=10)
    k.cyl("faucet_spout", 0.012, 0.14, (1.15, 0.2, 1.14), m["chrome"], verts=10, rot=(math.pi / 2, 0, 0))
    k.save("lab_bench", OUT, 1.8, preview=PREVIEW)


def lab_stool():
    m = M()
    k.cyl("seat", 0.19, 0.06, (0, 0, 0.64), m["blue"], verts=24, bevel=0.015)
    k.cyl("post", 0.025, 0.5, (0, 0, 0.36), m["chrome"], verts=12)
    k.torus("foot_ring", 0.17, 0.012, (0, 0, 0.26), m["chrome"])
    for i in range(5):
        a = i / 5 * math.tau
        k.box("leg", (0.26, 0.035, 0.03), (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.07), m["gray"], bevel=0.005, rot=(0, 0, a))
        k.sphere("caster", 0.03, (math.cos(a) * 0.24, math.sin(a) * 0.24, 0.03), m["rubber"], segs=10, rings=6)
    k.save("lab_stool", OUT, 0.7, preview=PREVIEW)


def flask_crate():
    m = M()
    W, D, H = 0.52, 0.36, 0.2
    k.box("crate_bottom", (W, D, 0.02), (0, 0, 0.01), m["blue"], bevel=0.004)
    for sx in (-1, 1):
        k.box("crate_side", (0.02, D, H), (sx * (W / 2 - 0.01), 0, H / 2), m["blue"], bevel=0.004)
    for sy in (-1, 1):
        k.box("crate_side", (W, 0.02, H), (0, sy * (D / 2 - 0.01), H / 2), m["blue"], bevel=0.004)
        k.box("crate_label", (0.2, 0.005, 0.07), (0, sy * (D / 2 + 0.0), H * 0.55), m["white"], bevel=0.0)
    for i in range(3):
        for j in range(2):
            flask(m, -0.16 + i * 0.16, -0.08 + j * 0.16, 0.02, ["liquid_b", "liquid_g", "liquid_a"][(i + j) % 3], r=0.055)
    k.save("flask_crate", OUT, 0.35, preview=PREVIEW)


def tool_cart():
    m = M()
    W, D = 0.8, 0.48
    for z in (0.2, 0.52, 0.86):
        k.box("tray", (W, D, 0.03), (0, 0, z), m["red"], bevel=0.008)
        for sy in (-1, 1):
            k.box("tray_lip", (W, 0.02, 0.06), (0, sy * (D / 2 - 0.01), z + 0.04), m["red"], bevel=0.004)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box("post", (0.03, 0.03, 0.78), (sx * (W / 2 - 0.02), sy * (D / 2 - 0.02), 0.5), m["gray"], bevel=0.004)
            k.cyl("wheel", 0.05, 0.035, (sx * (W / 2 - 0.05), sy * (D / 2 - 0.05), 0.05), m["rubber"], verts=14, rot=(math.pi / 2, 0, 0))
    k.cyl("handle", 0.016, D, (W / 2 + 0.06, 0, 0.98), m["chrome"], verts=10, rot=(math.pi / 2, 0, 0))
    for sy in (-1, 1):
        k.box("handle_arm", (0.08, 0.02, 0.02), (W / 2 + 0.02, sy * (D / 2 - 0.04), 0.94), m["chrome"], bevel=0.0)
    # 上の段: 工具（レンチ・ドライバー・ハンマー）と工具箱
    k.box("toolbox", (0.34, 0.2, 0.14), (-0.18, 0.06, 0.95), m["blue"], bevel=0.01)
    k.box("toolbox_handle", (0.18, 0.02, 0.03), (-0.18, 0.06, 1.04), m["rubber"], bevel=0.0)
    for i in range(3):
        k.box("wrench", (0.24, 0.03, 0.012), (0.18, -0.12 + i * 0.06, 0.885), m["chrome"], bevel=0.003, rot=(0, 0, 0.2 * i))
    k.cyl("driver", 0.012, 0.2, (0.18, 0.12, 0.885), m["chrome"], verts=8, rot=(0, math.pi / 2, 0))
    k.cyl("driver_grip", 0.02, 0.1, (0.05, 0.12, 0.885), m["yellow"], verts=10, rot=(0, math.pi / 2, 0))
    # 中の段: 部品の箱
    k.box("parts", (0.3, 0.3, 0.12), (0.15, 0, 0.6), m["offwhite"], bevel=0.006)
    k.save("tool_cart", OUT, 1.1, preview=PREVIEW)


# ---------------------------------------------------------------- 正門

def guard_booth():
    m = M()
    W, D, H = 2.2, 2.0, 2.5
    # 腰壁（白）と柱、上はガラス窓
    k.box("base", (W, D, 0.95), (0, 0, 0.475), m["white"], bevel=0.02)
    k.box("band", (W + 0.01, D + 0.01, 0.12), (0, 0, 0.98), m["blue"], bevel=0.005)
    k.box("glass", (W - 0.1, D - 0.1, 1.3), (0, 0, 1.69), m["window"], bevel=0.0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box("pillar", (0.1, 0.1, 1.35), (sx * (W / 2 - 0.05), sy * (D / 2 - 0.05), 1.7), m["white"], bevel=0.01)
    k.box("mullion_h", (W, D, 0.05), (0, 0, 2.0), m["white"], bevel=0.0)
    # 正面の受付窓（台）
    k.box("counter", (1.0, 0.25, 0.05), (0, -D / 2 - 0.1, 1.02), m["white"], bevel=0.008)
    # 屋根（張り出し）と軒の青いライン
    k.box("roof", (W + 0.6, D + 0.6, 0.18), (0, 0, H - 0.05 + 0.09), m["white"], bevel=0.02)
    k.box("roof_line", (W + 0.62, D + 0.62, 0.04), (0, 0, H - 0.04), m["glow_blue"], bevel=0.0)
    # 中: 机とモニター
    k.box("desk", (1.6, 0.5, 0.05), (0, -0.55, 0.92), m["offwhite"], bevel=0.005)
    for x in (-0.4, 0.4):
        k.box("monitor", (0.42, 0.04, 0.3), (x, -0.45, 1.15), m["rubber"], bevel=0.008)
        k.box("monitor_scr", (0.38, 0.01, 0.26), (x, -0.475, 1.15), m["screen"], bevel=0.0)
    # 屋根の上の回転灯（消えている）とアンテナ
    k.cyl("beacon", 0.1, 0.16, (0.7, 0.5, H + 0.12), k.mat("beacon_amber", (1.0, 0.6, 0.1), 0.2), verts=16)
    k.save("guard_booth", OUT, 2.7, preview=PREVIEW)


# ---------------------------------------------------------------- 格納庫

def charging_cradle():
    m = M()
    R = 2.2
    # 台座（2段の円盤）と、青く光る輪・八角の溝
    k.cyl("base", R, 0.2, (0, 0, 0.1), m["gray"], verts=48, bevel=0.02)
    k.cyl("deck", R - 0.25, 0.12, (0, 0, 0.26), m["white"], verts=48, bevel=0.02)
    k.torus("ring", R - 0.4, 0.04, (0, 0, 0.32), m["glow_blue"], major=48, minor=8)
    k.cyl("pad", 0.7, 0.03, (0, 0, 0.335), m["blue_dark"], verts=32)
    for i in range(8):
        a = i / 8 * math.tau
        k.box("rib", (0.5, 0.06, 0.03), (math.cos(a) * 1.2, math.sin(a) * 1.2, 0.335), m["steel"], bevel=0.0, rot=(0, 0, a))
    # 後ろの2本の支柱（黄色い差し色）と、上の梁・固定アーム
    for sx in (-1, 1):
        x = sx * 1.6
        k.box("pylon", (0.5, 0.6, 5.0), (x, 1.2, 2.5), m["white"], bevel=0.04)
        k.box("pylon_stripe", (0.52, 0.62, 0.3), (x, 1.2, 0.5), m["yellow"], bevel=0.01)
        k.box("pylon_light", (0.06, 0.02, 3.6), (x, 0.89, 2.6), m["glow_blue"], bevel=0.0)
        # 固定アーム（肩の高さで本体を挟む）
        k.box("clamp_arm", (0.9, 0.3, 0.25), (sx * 1.1, 0.6, 3.2), m["gray"], bevel=0.03)
        k.box("clamp_pad", (0.15, 0.4, 0.5), (sx * 0.62, 0.45, 3.2), m["rubber"], bevel=0.03)
        k.box("clamp_arm_low", (0.7, 0.25, 0.2), (sx * 1.2, 0.7, 1.6), m["gray"], bevel=0.03)
        # 支柱の根元から台座へ下りる太いケーブル
        k.cyl("cable", 0.08, 1.4, (x, 0.5, 0.5), m["rubber"], verts=12, rot=(0.9, 0, 0))
    k.box("beam", (3.8, 0.7, 0.5), (0, 1.2, 5.1), m["white"], bevel=0.04)
    k.box("beam_band", (3.82, 0.72, 0.12), (0, 1.2, 4.95), m["blue"], bevel=0.0)
    # 梁の下の頭部スキャナ（青く光る）
    k.cyl("scanner", 0.45, 0.2, (0, 0.6, 4.7), m["gray"], verts=24)
    k.cyl("scanner_lens", 0.38, 0.03, (0, 0.6, 4.59), m["glow_blue"], verts=24)
    # 背面の操作盤
    k.box("console", (1.4, 0.5, 1.1), (0, 1.9, 0.55), m["white"], bevel=0.02)
    k.box("console_screen", (1.1, 0.02, 0.5), (0, 1.64, 0.85), m["screen"], bevel=0.0, rot=(-0.3, 0, 0))
    k.save("charging_cradle", OUT, 5.4, preview=PREVIEW)


def beer_server():
    m = M()
    W, D, H = 3.0, 0.9, 1.05
    # カウンター（白・青い帯・ステンレスの天板）
    k.box("counter", (W, D, H - 0.05), (0, 0, (H - 0.05) / 2), m["white"], bevel=0.02)
    k.box("counter_band", (W + 0.01, D + 0.01, 0.1), (0, 0, 0.75), m["blue"], bevel=0.0)
    k.box("counter_glow", (W - 0.2, 0.01, 0.03), (0, -D / 2 - 0.005, 0.08), m["glow_blue"], bevel=0.0)
    k.box("counter_top", (W + 0.06, D + 0.06, 0.05), (0, 0, H - 0.025), m["steel"], bevel=0.008)
    # サーバ本体（ステンレスの塔）と、注ぎ口3本・受け皿
    k.box("tower", (1.3, 0.35, 0.55), (0, 0.15, H + 0.275), m["chrome"], bevel=0.03)
    k.box("tower_panel", (1.1, 0.01, 0.2), (0, -0.03, H + 0.4), m["blue"], bevel=0.0)
    for i in range(3):
        x = -0.4 + i * 0.4
        k.cyl("tap", 0.03, 0.14, (x, -0.06, H + 0.2), m["chrome"], verts=12, rot=(math.pi / 2, 0, 0))
        k.cyl("tap_nozzle", 0.018, 0.08, (x, -0.12, H + 0.15), m["chrome"], verts=10)
        k.box("tap_lever", (0.04, 0.04, 0.22), (x, -0.12, H + 0.36), m["rubber"], bevel=0.01)
    k.box("drip_tray", (1.2, 0.2, 0.03), (0, -0.15, H + 0.015), m["steel"], bevel=0.004)
    # 注いである大ジョッキ2つ
    for x in (-0.95, 0.95):
        k.cyl("mug_beer", 0.08, 0.18, (x, -0.15, H + 0.09), m["beer"], verts=16)
        k.cyl("mug_foam", 0.082, 0.05, (x, -0.15, H + 0.205), m["foam"], verts=16)
        k.torus("mug_handle", 0.05, 0.012, (x + 0.1, -0.15, H + 0.1), m["glass"], rot=(math.pi / 2, 0, 0))
    # カウンターの後ろの樽（ステンレス）2本
    for x in (-1.0, 1.0):
        k.cyl("keg", 0.24, 0.6, (x, 0.75, 0.3), m["steel"], verts=24)
        for z in (0.06, 0.54):
            k.torus("keg_ring", 0.24, 0.02, (x, 0.75, z), m["chrome"])
        k.cyl("keg_coupler", 0.06, 0.08, (x, 0.75, 0.64), m["chrome"], verts=12)
    k.save("beer_server", OUT, 1.7, preview=PREVIEW)


def catwalk():
    m = M()
    L, W, Z = 6.0, 1.4, 3.4
    # 床（縞鋼板の代わりに黄色い枠＋灰色の床板）
    k.box("deck", (L, W, 0.08), (0, 0, Z), m["gray"], bevel=0.005)
    for sy in (-1, 1):
        k.box("deck_edge", (L, 0.08, 0.2), (0, sy * (W / 2 - 0.04), Z - 0.04), m["yellow"], bevel=0.005)
    for i in range(7):
        k.box("deck_cross", (0.06, W, 0.12), (-L / 2 + 0.03 + i * (L - 0.06) / 6, 0, Z - 0.1), m["yellow"], bevel=0.0)
    # 手すり（両側。上段・中段・支柱）
    for sy in (-1, 1):
        y = sy * (W / 2 - 0.03)
        for z in (Z + 1.05, Z + 0.55):
            k.box("rail", (L, 0.05, 0.05), (0, y, z), m["yellow"], bevel=0.008)
        k.box("toe_board", (L, 0.02, 0.12), (0, y, Z + 0.1), m["yellow"], bevel=0.0)
        for i in range(5):
            k.box("rail_post", (0.05, 0.05, 1.05), (-L / 2 + 0.03 + i * (L - 0.06) / 4, y, Z + 0.55), m["yellow"], bevel=0.005)
    # 脚（両端の2本ずつ）と筋交い
    for sx in (-1, 1):
        x = sx * (L / 2 - 0.15)
        for sy in (-1, 1):
            k.box("leg", (0.12, 0.12, Z), (x, sy * (W / 2 - 0.1), Z / 2), m["yellow"], bevel=0.008)
        k.box("brace", (0.06, W - 0.2, 0.06), (x, 0, Z * 0.35), m["yellow"], bevel=0.0)
        k.box("foot", (0.3, W, 0.04), (x, 0, 0.02), m["gray"], bevel=0.0)
    k.save("catwalk", OUT, 4.5, preview=PREVIEW)


def catwalk_stairs():
    m = M()
    Z, W = 3.4, 1.0
    n = 17
    run = 0.27
    L = n * run
    # 段（-Y 側が下、+Y 側が上）
    for i in range(n):
        y = -L / 2 + run * (i + 0.5)
        z = Z * (i + 1) / n
        k.box("step", (W, run - 0.02, 0.05), (0, y, z - 0.025), m["gray"], bevel=0.004)
        k.box("step_nose", (W, 0.03, 0.05), (0, y - run / 2 + 0.02, z - 0.02), m["yellow"], bevel=0.0)
    ang = math.atan2(Z, L)
    hyp = math.hypot(Z, L)
    for sx in (-1, 1):
        x = sx * (W / 2 + 0.04)
        k.box("stringer", (0.06, hyp, 0.25), (x, 0, Z / 2 - 0.1), m["yellow"], bevel=0.005, rot=(ang, 0, 0))
        k.box("handrail", (0.05, hyp, 0.05), (x, 0, Z / 2 + 0.95), m["yellow"], bevel=0.005, rot=(ang, 0, 0))
        for f in (0.1, 0.5, 0.9):
            y = -L / 2 + L * f
            z = Z * f
            k.box("handrail_post", (0.05, 0.05, 1.0), (x, y, z + 0.5), m["yellow"], bevel=0.0)
        k.box("leg_top", (0.1, 0.1, Z), (x, L / 2 - 0.05, Z / 2), m["yellow"], bevel=0.005)
    k.save("catwalk_stairs", OUT, 4.4, preview=PREVIEW)


for fn in (lab_bench, lab_stool, flask_crate, tool_cart, guard_booth, charging_cradle, beer_server, catwalk, catwalk_stairs):
    if ONLY and fn.__name__ not in ONLY:
        continue
    k.reset()
    fn()
