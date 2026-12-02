"""テレビ局ステージ（楽屋の廊下・ニュースのセット・クイズ番組のセット）の大道具・小物。
架空のテレビ局なので、局名・ロゴ・実在の番組名は入れない。

- folding_chair: パイプ椅子（殴ると飛ぶ）
- equipment_case: 機材ケース（黒い樹脂＋アルミの縁・留め金。殴ると飛ぶ）
- hand_cart: 平台車（機材ケース2つを積んだ状態）
- catering_box: ケータリングの箱（弁当・飲み物を詰めた浅い箱。殴ると飛ぶ）
- cue_stand: カンペのスケッチブック台（イーゼルに大きなスケッチブック。殴ると飛ぶ）
- flower_stand: 花のスタンド（祝い花。3本脚のスタンドに丸い花飾り。殴ると飛ぶ）
- studio_camera: スタジオカメラ（ペデスタル台車＋大きなカメラ本体・ビューファインダー・パン棒・テレプロンプター）
- spot_light: 吊りバトン用の照明器具（フレネルの灯体。レンズが光る）
- softbox_light: スタンド照明（三脚＋ソフトボックス）
- news_desk: ニュースデスク（天板・正面の光る帯・モニター2台）
- quiz_podium: クイズの回答席（台＋早押しボタン＋正面の名札の板。ボタンと縁が光る）
正面は -Y、上は +Z、原点は足元の中心。1回の実行で全部を書き出す。

blender --background --python tv_props.py -- --out ../models3d/blender/tv [--only studio_camera] [--no-preview]
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import propkit as k  # noqa: E402

OUT = k.out_dir()
PREVIEW = "--no-preview" not in sys.argv
ONLY = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else []


def M():
    return dict(
        black=k.mat("black_plastic", (0.04, 0.04, 0.045), 0.45),
        matte=k.mat("matte_black", (0.07, 0.07, 0.075), 0.8),
        alu=k.mat("aluminium", (0.78, 0.79, 0.8), 0.28, 1.0),
        steel=k.mat("steel", (0.6, 0.61, 0.63), 0.35, 1.0),
        chrome=k.mat("chrome", (0.86, 0.87, 0.89), 0.12, 1.0),
        gray=k.mat("gray_metal", (0.32, 0.33, 0.35), 0.5, 0.6),
        rubber=k.mat("rubber", (0.03, 0.03, 0.03), 0.9),
        white=k.mat("white_laminate", (0.92, 0.92, 0.9), 0.45),
        cardboard=k.mat("cardboard", (0.7, 0.54, 0.34), 0.9),
        paper=k.mat("paper", (0.97, 0.96, 0.93), 0.8),
        glass=k.mat("lens_glass", (0.1, 0.12, 0.16), 0.05, 0.5),
        screen=k.mat("screen_blue", (0.2, 0.4, 0.95), 0.2, emit=(0.35, 0.6, 1.0), emit_strength=2.0),
        warm=k.mat("lamp_warm", (1.0, 0.92, 0.75), 0.3, emit=(1.0, 0.88, 0.65), emit_strength=5.0),
        tally=k.mat("tally_red", (0.9, 0.05, 0.05), 0.3, emit=(1.0, 0.08, 0.05), emit_strength=4.0),
    )


# ---------------------------------------------------------------- 楽屋の廊下

def folding_chair():
    """パイプ椅子。座面・背もたれは紺のビニール、脚は銀のパイプ"""
    m = M()
    vinyl = k.mat("vinyl_navy", (0.1, 0.13, 0.28), 0.55)
    for sx in (-0.2, 0.2):
        # 前脚（前へ少し開く）と後ろ脚（背もたれまで通る）
        k.cyl("leg_front", 0.013, 0.48, (sx, -0.2, 0.23), m["chrome"], verts=10, rot=(math.radians(-10), 0, 0))
        k.cyl("leg_back", 0.013, 0.92, (sx, 0.17, 0.45), m["chrome"], verts=10, rot=(math.radians(8), 0, 0))
        k.cyl("foot", 0.016, 0.42, (sx, -0.02, 0.01), m["rubber"], verts=8, rot=(math.pi / 2, 0, 0))
    k.cyl("brace", 0.01, 0.4, (0, 0.08, 0.2), m["chrome"], verts=8, rot=(0, math.pi / 2, 0))
    k.box("seat", (0.42, 0.4, 0.05), (0, -0.02, 0.46), vinyl, bevel=0.02)
    k.box("back", (0.4, 0.04, 0.2), (0, 0.22, 0.78), vinyl, bevel=0.015, rot=(math.radians(-8), 0, 0))
    k.save("folding_chair", OUT, 0.9, preview=PREVIEW)


def _case(m, w, d, h, z0=0.0, x0=0.0, y0=0.0):
    """機材ケース1つ（黒い板＋アルミの縁取り・角金具・留め金・取っ手）"""
    k.box("case_body", (w, d, h), (x0, y0, z0 + h / 2), m["black"], bevel=0.012)
    for z in (z0 + 0.015, z0 + h - 0.015, z0 + h * 0.62):
        k.box("case_rim", (w + 0.012, d + 0.012, 0.025), (x0, y0, z), m["alu"], bevel=0.004)
    for sx in (-w / 2, w / 2):
        for sy in (-d / 2, d / 2):
            k.box("case_edge", (0.03, 0.03, h), (x0 + sx, y0 + sy, z0 + h / 2), m["alu"], bevel=0.006)
    for sx in (-w / 4, w / 4):
        k.box("latch", (0.07, 0.02, 0.05), (x0 + sx, y0 - d / 2 - 0.01, z0 + h * 0.62), m["chrome"], bevel=0.005)
    k.box("handle", (0.16, 0.03, 0.025), (x0, y0, z0 + h + 0.02), m["black"], bevel=0.008)
    k.box("label", (w * 0.35, 0.005, h * 0.18), (x0 - w * 0.2, y0 - d / 2 - 0.004, z0 + h * 0.3), m["paper"], bevel=0.0)


def equipment_case():
    m = M()
    _case(m, 0.7, 0.45, 0.42)
    for sx in (-0.28, 0.28):
        for sy in (-0.16, 0.16):
            k.cyl("caster", 0.035, 0.03, (sx, sy, -0.0), m["rubber"], verts=12, rot=(0, math.pi / 2, 0))
    k.save("equipment_case", OUT, 0.5, preview=PREVIEW)


def hand_cart():
    """平台車（ハンドル付き）に機材ケース2つ"""
    m = M()
    blue = k.mat("cart_blue", (0.12, 0.3, 0.65), 0.5)
    k.box("deck", (0.9, 0.6, 0.06), (0, 0, 0.15), blue, bevel=0.01)
    k.box("deck_mat", (0.86, 0.56, 0.01), (0, 0, 0.185), m["rubber"], bevel=0.0)
    for sx in (-0.36, 0.36):
        for sy in (-0.22, 0.22):
            k.cyl("wheel", 0.055, 0.04, (sx, sy, 0.055), m["rubber"], verts=14, rot=(0, math.pi / 2, 0))
            k.box("wheel_fork", (0.06, 0.04, 0.06), (sx, sy, 0.11), m["steel"], bevel=0.005)
    for sx in (-0.26, 0.26):
        k.cyl("handle_post", 0.014, 0.85, (sx, 0.3, 0.6), m["steel"], verts=10)
    k.cyl("handle_bar", 0.016, 0.56, (0, 0.3, 1.02), m["steel"], verts=10, rot=(0, math.pi / 2, 0))
    _case(m, 0.72, 0.48, 0.36, z0=0.19, x0=-0.06, y0=-0.02)
    _case(m, 0.5, 0.36, 0.28, z0=0.57, x0=-0.08, y0=-0.04)
    k.save("hand_cart", OUT, 1.1, preview=PREVIEW)


def catering_box():
    """ケータリングの浅い箱。中に弁当の包みとペットボトル"""
    m = M()
    k.box("tray", (0.6, 0.4, 0.04), (0, 0, 0.02), m["cardboard"], bevel=0.004)
    for sx in (-0.3, 0.3):
        k.box("wall_x", (0.01, 0.4, 0.16), (sx, 0, 0.08), m["cardboard"], bevel=0.002)
    for sy in (-0.2, 0.2):
        k.box("wall_y", (0.6, 0.01, 0.16), (0, sy, 0.08), m["cardboard"], bevel=0.002)
    wraps = [(0.85, 0.2, 0.15), (0.95, 0.75, 0.2), (0.2, 0.5, 0.3), (0.9, 0.9, 0.88)]
    for i in range(4):
        x = -0.2 + (i % 2) * 0.2
        y = -0.09 + (i // 2) * 0.18
        k.box("bento", (0.18, 0.15, 0.06), (x, y, 0.07), k.mat(f"wrap_{i}", wraps[i], 0.7), bevel=0.01)
        k.box("bento_lid", (0.17, 0.14, 0.02), (x, y, 0.11), k.mat("lid_clear", (0.85, 0.88, 0.9), 0.2), bevel=0.005)
    for j in range(3):
        k.cyl("bottle", 0.03, 0.2, (0.2, -0.12 + j * 0.12, 0.14), k.mat("bottle_tea", (0.45, 0.6, 0.25), 0.2), verts=12)
        k.cyl("cap", 0.016, 0.03, (0.2, -0.12 + j * 0.12, 0.255), m["white"], verts=10)
    k.save("catering_box", OUT, 0.3, preview=PREVIEW)


def flower_stand():
    """祝い花のスタンド。3本脚の台に、丸い花飾り（赤・白・黄の花）と紅白のリボン。高さ1.8m"""
    m = M()
    wood = k.mat("stand_wood", (0.55, 0.4, 0.25), 0.7)
    for i in range(3):
        a = i / 3 * math.tau
        k.cyl("leg", 0.018, 1.3, (math.cos(a) * 0.14, math.sin(a) * 0.14, 0.63), wood, verts=8,
              rot=(math.sin(a) * 0.18, -math.cos(a) * 0.18, 0))
    k.cyl("ring", 0.36, 0.06, (0, 0, 1.4), k.mat("leaf_dark", (0.1, 0.3, 0.12), 0.7), verts=24, rot=(math.pi / 2, 0, 0))
    k.cyl("disc", 0.34, 0.08, (0, 0.02, 1.4), k.mat("leaf", (0.15, 0.42, 0.16), 0.7), verts=24, rot=(math.pi / 2, 0, 0))
    cols = [(0.92, 0.15, 0.25), (0.98, 0.96, 0.95), (1.0, 0.82, 0.2), (0.95, 0.5, 0.7)]
    n = 0
    for ring, cnt in ((0.27, 14), (0.16, 9), (0.0, 1)):
        for j in range(cnt):
            a = j / max(cnt, 1) * math.tau
            c = cols[n % len(cols)] if ring > 0 else cols[0]
            k.sphere("flower", 0.075 if ring > 0 else 0.1, (math.cos(a) * ring, -0.05, 1.4 + math.sin(a) * ring),
                     k.mat(f"petal_{n % 4}", c, 0.7), scale=(1, 0.6, 1), segs=10, rings=6)
            n += 1
    for sx in (-0.08, 0.08):
        k.box("ribbon", (0.08, 0.01, 0.6), (sx, -0.06, 0.95), k.mat("ribbon_red" if sx < 0 else "ribbon_white",
              (0.85, 0.1, 0.12) if sx < 0 else (0.97, 0.97, 0.97), 0.6), bevel=0.0, rot=(0, sx * 1.5, 0))
    k.box("tag", (0.14, 0.01, 0.5), (0, -0.07, 0.75), m["paper"], bevel=0.0)
    k.save("flower_stand", OUT, 1.8, preview=PREVIEW)


def cue_stand():
    """カンペのイーゼル。大きなスケッチブック（白い紙に黒い文字の帯）"""
    m = M()
    wood = k.mat("easel_wood", (0.62, 0.46, 0.3), 0.7)
    for sx in (-0.3, 0.3):
        k.box("leg", (0.035, 0.035, 1.55), (sx, 0, 0.77), wood, bevel=0.005, rot=(math.radians(-6), 0, -sx * 0.25))
    k.box("rear_leg", (0.035, 0.035, 1.5), (0, 0.32, 0.72), wood, bevel=0.005, rot=(math.radians(18), 0, 0))
    k.box("ledge", (0.75, 0.08, 0.03), (0, -0.07, 0.7), wood, bevel=0.005)
    k.box("cover", (0.7, 0.025, 0.5), (0, -0.04, 0.97), k.mat("sketch_cover", (0.15, 0.3, 0.6), 0.7), bevel=0.006, rot=(math.radians(-6), 0, 0))
    k.box("page", (0.66, 0.01, 0.46), (0, -0.062, 0.97), m["paper"], bevel=0.0, rot=(math.radians(-6), 0, 0))
    ink = k.mat("ink", (0.05, 0.05, 0.05), 0.8)
    for i, w in enumerate((0.5, 0.36, 0.44)):
        k.box("text_line", (w, 0.004, 0.05), (0, -0.07, 1.1 - i * 0.12), ink, bevel=0.0, rot=(math.radians(-6), 0, 0))
    k.cyl("ring", 0.012, 0.6, (0, -0.05, 1.22), m["steel"], verts=8, rot=(0, math.pi / 2, 0))
    k.save("cue_stand", OUT, 1.5, preview=PREVIEW)


# ---------------------------------------------------------------- スタジオ

def studio_camera():
    """スタジオカメラ。ペデスタル（三脚の台車＋伸縮柱＋操縦リング）に、大きな箱型の本体・レンズ・
    テレプロンプター（前の斜めガラス）・横のビューファインダー・後ろのパン棒2本・上の赤いタリーランプ"""
    m = M()
    for i in range(3):
        a = i / 3 * math.tau + math.pi / 2
        k.box("base_arm", (0.5, 0.1, 0.08), (math.cos(a) * 0.25, math.sin(a) * 0.25, 0.14), m["gray"], bevel=0.015, rot=(0, 0, a))
        k.cyl("wheel", 0.08, 0.05, (math.cos(a) * 0.48, math.sin(a) * 0.48, 0.08), m["rubber"], verts=16, rot=(0, math.pi / 2, a))
        k.cyl("wheel_cap", 0.03, 0.06, (math.cos(a) * 0.48, math.sin(a) * 0.48, 0.08), m["steel"], verts=10, rot=(0, math.pi / 2, a))
    k.cyl("column_low", 0.13, 0.6, (0, 0, 0.45), m["gray"], verts=20)
    k.cyl("column_up", 0.09, 0.45, (0, 0, 0.95), m["steel"], verts=20)
    k.torus("steer_ring", 0.3, 0.018, (0, 0, 1.0), m["black"])
    k.box("head", (0.2, 0.2, 0.15), (0, 0, 1.24), m["black"], bevel=0.02)
    # 本体
    k.box("body", (0.36, 0.62, 0.36), (0, 0.05, 1.5), k.mat("camera_body", (0.16, 0.17, 0.19), 0.45, 0.3), bevel=0.03)
    k.box("body_side", (0.37, 0.4, 0.06), (0, 0.1, 1.36), m["gray"], bevel=0.01)
    # レンズとテレプロンプター（前）
    k.cyl("lens", 0.11, 0.35, (0, -0.42, 1.5), m["black"], verts=24, rot=(math.pi / 2, 0, 0))
    k.cyl("lens_glass", 0.09, 0.01, (0, -0.6, 1.5), m["glass"], verts=24, rot=(math.pi / 2, 0, 0))
    k.box("prompter_hood", (0.5, 0.42, 0.04), (0, -0.48, 1.76), m["matte"], bevel=0.01)
    for sx in (-0.25, 0.25):
        k.box("prompter_side", (0.03, 0.42, 0.5), (sx, -0.48, 1.52), m["matte"], bevel=0.008)
    k.box("prompter_screen", (0.46, 0.04, 0.32), (0, -0.33, 1.52), m["screen"], bevel=0.0, rot=(math.radians(-40), 0, 0))
    # ビューファインダー・パン棒・タリー
    k.box("viewfinder", (0.24, 0.2, 0.18), (0.0, 0.32, 1.8), m["black"], bevel=0.02)
    k.box("vf_screen", (0.2, 0.01, 0.14), (0.0, 0.425, 1.8), k.mat("vf_glow", (0.3, 0.35, 0.4), 0.2, emit=(0.5, 0.6, 0.7), emit_strength=1.2), bevel=0.0)
    for sx in (-0.18, 0.18):
        k.cyl("pan_bar", 0.02, 0.8, (sx * 1.3, 0.7, 1.32), m["steel"], verts=10, rot=(math.radians(70), 0, sx * -1.6))
        k.cyl("pan_grip", 0.03, 0.14, (sx * 2.6, 1.05, 1.2), m["rubber"], verts=10, rot=(math.radians(70), 0, sx * -1.6))
    k.box("tally", (0.1, 0.06, 0.05), (0, -0.05, 1.71), m["tally"], bevel=0.01)
    k.save("studio_camera", OUT, 1.9, preview=PREVIEW)


def spot_light():
    """吊りバトン用の照明器具（フレネル）。上にクランプ、U字のヨーク、円筒の灯体、前のレンズが光る"""
    m = M()
    k.box("clamp", (0.08, 0.08, 0.1), (0, 0, 0.6), m["black"], bevel=0.01)
    k.box("yoke_top", (0.36, 0.04, 0.03), (0, 0, 0.53), m["black"], bevel=0.005)
    for sx in (-0.17, 0.17):
        k.box("yoke_arm", (0.03, 0.04, 0.3), (sx, 0, 0.39), m["black"], bevel=0.005)
    # 灯体は少し下（前）へ傾ける
    tilt = (math.radians(-55), 0, 0)
    k.cyl("housing", 0.13, 0.36, (0, -0.02, 0.28), m["matte"], verts=20, rot=tilt)
    k.cyl("lens", 0.115, 0.02, (0, -0.19, 0.165), m["warm"], verts=20, rot=tilt)
    k.cyl("lens_rim", 0.135, 0.03, (0, -0.175, 0.175), m["black"], verts=20, rot=tilt)
    k.save("spot_light", OUT, 0.7, preview=PREVIEW)


def softbox_light():
    """三脚スタンドのソフトボックス照明（白く光る面）"""
    m = M()
    for i in range(3):
        a = i / 3 * math.tau
        k.cyl("leg", 0.012, 0.75, (math.cos(a) * 0.22, math.sin(a) * 0.22, 0.32), m["black"], verts=8,
              rot=(math.sin(a) * 0.65, -math.cos(a) * 0.65, 0))
    k.cyl("pole", 0.016, 1.4, (0, 0, 1.25), m["black"], verts=10)
    k.box("box", (0.6, 0.35, 0.6), (0, 0.05, 1.95), m["matte"], bevel=0.02, rot=(math.radians(-10), 0, 0))
    k.box("diffuser", (0.56, 0.01, 0.56), (0, -0.13, 1.92), k.mat("diffuser", (1.0, 0.98, 0.94), 0.5, emit=(1.0, 0.97, 0.9), emit_strength=4.0),
          bevel=0.0, rot=(math.radians(-10), 0, 0))
    k.save("softbox_light", OUT, 2.3, preview=PREVIEW)


def news_desk():
    """ニュースデスク。幅3.2m。弧を描く前板、正面の青く光る帯、天板の上にモニター2台と原稿"""
    m = M()
    navy = k.mat("desk_navy", (0.08, 0.12, 0.24), 0.35, 0.2)
    top = k.mat("desk_top", (0.9, 0.9, 0.92), 0.2, 0.0)
    glow = k.mat("desk_glow", (0.2, 0.55, 1.0), 0.3, emit=(0.3, 0.65, 1.0), emit_strength=4.0)
    n = 7
    R = 3.2
    for i in range(n):
        a = (i - (n - 1) / 2) * 0.09
        x = math.sin(a) * R
        y = -math.cos(a) * R + R - 0.0
        k.box("front", (0.5, 0.08, 0.72), (x, y - 0.3, 0.38), navy, bevel=0.01, rot=(0, 0, a))
        k.box("glow_band", (0.5, 0.01, 0.06), (x, y - 0.345, 0.55), glow, bevel=0.0, rot=(0, 0, a))
        k.box("glow_band_low", (0.5, 0.01, 0.02), (x, y - 0.345, 0.08), glow, bevel=0.0, rot=(0, 0, a))
        k.box("top", (0.52, 0.8, 0.05), (x, y + 0.05, 0.77), top, bevel=0.012, rot=(0, 0, a))
    k.box("back_panel", (3.0, 0.04, 0.6), (0, 0.48, 0.38), navy, bevel=0.005)
    for sx in (-0.9, 0.9):
        k.box("monitor", (0.42, 0.03, 0.28), (sx, 0.25, 0.98), m["black"], bevel=0.01, rot=(math.radians(-15), 0, 0))
        k.box("monitor_scr", (0.38, 0.01, 0.24), (sx, 0.234, 0.98), m["screen"], bevel=0.0, rot=(math.radians(-15), 0, 0))
        k.box("monitor_stand", (0.04, 0.06, 0.16), (sx, 0.29, 0.86), m["steel"], bevel=0.005)
    for sx in (-0.4, 0.45):
        k.box("script", (0.21, 0.3, 0.01), (sx, 0.05, 0.8), m["paper"], bevel=0.0, rot=(0, 0, sx * 0.3))
    k.cyl("mic_base", 0.04, 0.02, (0.0, 0.05, 0.8), m["black"], verts=12)
    k.cyl("mic_stem", 0.006, 0.25, (0.0, 0.0, 0.92), m["black"], verts=8, rot=(math.radians(-25), 0, 0))
    k.save("news_desk", OUT, 1.1, preview=PREVIEW)


def quiz_podium():
    """クイズの回答席。前すぼまりの台、天板に赤い早押しボタン、正面の名札の板（白）と光る縁（白。ゲーム側で色の帯を重ねる）"""
    m = M()
    body = k.mat("podium_white", (0.95, 0.95, 0.97), 0.3)
    rim = k.mat("podium_rim", (1.0, 0.95, 0.85), 0.3, emit=(1.0, 0.92, 0.75), emit_strength=3.0)
    btn = k.mat("buzzer_red", (0.9, 0.08, 0.06), 0.25, emit=(1.0, 0.1, 0.05), emit_strength=1.2)
    k.box("body", (0.9, 0.6, 1.0), (0, 0, 0.5), body, bevel=0.03)
    k.box("top", (1.0, 0.7, 0.05), (0, 0, 1.03), m["black"], bevel=0.015)
    for z in (0.08, 0.96):
        k.box("rim", (0.92, 0.62, 0.025), (0, 0, z), rim, bevel=0.0)
    k.box("name_plate", (0.72, 0.01, 0.28), (0, -0.305, 0.72), m["black"], bevel=0.0)
    k.cyl("buzzer_base", 0.1, 0.04, (0, -0.1, 1.07), m["chrome"], verts=24)
    k.sphere("buzzer", 0.085, (0, -0.1, 1.09), btn, scale=(1, 1, 0.55), segs=20, rings=10)
    k.save("quiz_podium", OUT, 1.2, preview=PREVIEW)


for fn in (folding_chair, equipment_case, hand_cart, catering_box, flower_stand, cue_stand, studio_camera, spot_light,
           softbox_light, news_desk, quiz_podium):
    if ONLY and fn.__name__ not in ONLY:
        continue
    k.reset()
    fn()
