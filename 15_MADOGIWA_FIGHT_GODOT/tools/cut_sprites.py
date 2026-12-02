"""キャラクターシート（02_CHARACTERS）から戦闘用の立ち絵スプライトを切り出す。

画像は新規生成せず、正典シートの絵をそのまま切り出して背景だけ透過する。
出力先: textures/fighters/

使い方（Pillow / numpy / scipy が必要）:
    python tools/cut_sprites.py
"""
from __future__ import annotations

import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

ROOT = pathlib.Path(__file__).resolve().parents[1]
CHARS = ROOT.parent / "02_CHARACTERS"
OUT = ROOT / "textures/fighters"
MAX_H = 560  # 書き出す最大の高さ(px)。画面上では高さ ~360px 程度で表示する

# そば屋の脚の間に残る床の影（白いスニーカーと背景の色が近く、色だけでは抜けない）
SOBAYA_LEG_GAP = [(207, 600), (166, 700), (147, 800), (141, 830), (141, 886), (232, 886), (232, 830), (231, 800), (223, 700)]

# id: (元画像, 切り出し矩形(left, top, right, bottom), 背景許容差, 消す矩形[], 影も抜くか)
# 影も抜くか: True=全体 / False=抜かない / 小数=下から その割合の行だけ（足元の床の影）
#   "edge"=輪郭で止まる塗りつぶし（白い服・靴が背景色に近いシート向け。許容差は大きめにする）
# 消す範囲の多角形は、背景判定のあとで必ず透明にする。
# 座標はすべて元画像の座標。消す範囲（矩形 or 多角形）は文字ラベルや影など人物以外を背景色で塗りつぶす。
SPRITES = {
    "sobaya": ("Sobaya_sheet.png", (12, 108, 408, 900), 40, [SOBAYA_LEG_GAP], "edge"),
    "takosan": ("Takosan_sheet.png", (105, 138, 400, 505), 22, [], True),
    "tokun": ("Tokun_sheet.png", (70, 50, 418, 872), 18, [(70, 50, 172, 190), (70, 50, 208, 96)], False),
    "yotan": ("Yotan_sheet.png", (522, 42, 780, 512), 18, [], False),
    "fukuchan": ("Fukuchan.jpg", (0, 0, 1378, 2356), 14, [], False),
    "yametaro": ("Yametaro_sheet.png", (262, 12, 518, 505), 20, [], True),
    "okayaman": ("Okayaman_sheet.png", (12, 62, 512, 565), 20, [], False),
    "yumemin": ("Yumemin_sheet.png", (12, 118, 485, 498), 22, [], True),
    "iisan": ("Iisan_sheet.png", (28, 12, 338, 648), 16, [], False),
    # いーさんの必殺技（高速土下座）用。シート右下の完全土下座をそのまま使う
    "iisan_dogeza": ("Iisan_sheet.png", (715, 688, 1300, 950), 16, [], False),
}


def cut(src: str, box, tol: int, erase, drop_shadow) -> Image.Image:
    im = Image.open(CHARS / src).convert("RGB")
    arr = np.asarray(im).astype(np.int16).copy()
    l, t, r, b = box
    for shape in erase:
        if isinstance(shape, list):
            continue  # 多角形は後で「必ず透明にする範囲」として使う
        else:
            el, et, er, eb = shape
            # 矩形のすぐ下（背景が見えている帯）の色で塗る
            arr[et:eb, el:er] = np.median(arr[eb:eb + 6, el:er].reshape(-1, 3), axis=0)
    crop = arr[t:b, l:r]
    h, w, _ = crop.shape
    border = np.concatenate([crop[0], crop[-1], crop[:, 0], crop[:, -1]])
    bg = np.median(border, axis=0)
    # 背景に近い画素。上下でグラデーションがあるシートに備え、行ごとの背景色も見る
    row_bg = np.median(np.stack([crop[:, :6].reshape(h, -1, 3).mean(1), crop[:, -6:].reshape(h, -1, 3).mean(1)]), axis=0)
    diff_global = np.abs(crop - bg).max(axis=2)
    diff_row = np.abs(crop - row_bg[:, None, :]).max(axis=2)
    near = np.minimum(diff_global, diff_row) <= tol
    # 薄い影（彩度が低く背景より少し暗い画素）も背景とみなす
    chroma = crop.max(axis=2) - crop.min(axis=2)
    lum = crop.mean(axis=2)
    shadow = (chroma <= 14) & (lum >= bg.mean() - 70) & (lum <= bg.mean() + 4)
    def flood_background(cand):
        labels, _ = ndimage.label(cand)
        edge_labels = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
        return np.isin(labels, edge_labels[edge_labels != 0])

    if drop_shadow == "edge":
        # 色の近さだけの塗りつぶし（白いシャツの肩が残る）と、輪郭で止まる塗りつぶし（白い靴が残る）の
        # どちらかで人物と判定された画素を残す
        lum_s = ndimage.gaussian_filter(crop.astype(float).mean(axis=2), 1.0)
        grad = np.hypot(ndimage.sobel(lum_s, 0), ndimage.sobel(lum_s, 1))
        by_color = flood_background(np.minimum(diff_global, diff_row) <= 10)
        by_edge = ndimage.binary_dilation(flood_background((np.abs(crop - bg).max(axis=2) <= tol) & (grad < 20)), iterations=1)
        background = by_color & by_edge
    else:
        if drop_shadow is True:
            cand = near | shadow
        elif drop_shadow:
            rows = np.arange(h)[:, None] >= h * (1 - drop_shadow)
            cand = near | (shadow & rows)
        else:
            cand = near
        background = flood_background(cand)
    fg = ~background
    for shape in erase:
        if isinstance(shape, list):
            m = Image.new("L", (w, h), 0)
            ImageDraw.Draw(m).polygon([(x - l, y - t) for x, y in shape], fill=255)
            fg &= np.asarray(m) == 0
    # 小さなゴミを除き、穴を埋める
    fg = ndimage.binary_opening(fg, iterations=1)
    lab, n = ndimage.label(fg)
    if n > 1:
        sizes = ndimage.sum(fg, lab, range(1, n + 1))
        # 輪郭モードは首で頭が分かれることがあるので、小さめの部品も残す
        ratio = 0.02 if drop_shadow == "edge" else 0.1
        keep = np.isin(lab, 1 + np.flatnonzero(sizes >= sizes.max() * ratio))
        fg = keep
    alpha = Image.fromarray((fg * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
    rgba = Image.fromarray(crop.clip(0, 255).astype(np.uint8)).convert("RGBA")
    rgba.putalpha(alpha)
    bbox = rgba.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    rgba = rgba.crop(bbox)
    if rgba.height > MAX_H:
        rgba = rgba.resize((round(rgba.width * MAX_H / rgba.height), MAX_H), Image.LANCZOS)
    return rgba


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for cid, (src, box, tol, erase, drop_shadow) in SPRITES.items():
        img = cut(src, box, tol, erase, drop_shadow)
        img.save(OUT / f"{cid}.png", optimize=True)
        print(f"{cid}: {img.size}")


if __name__ == "__main__":
    main()
