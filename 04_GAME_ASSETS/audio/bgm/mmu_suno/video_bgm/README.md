# 窓際族物語 動画向け汎用 BGM（2026-11-29）

Suno（Pro Plan、モデル v6、ボーカルなし `instrumental: true`）で制作・厳選し、2026-11-29 にダウンロードした **動画制作向けの汎用 BGM 9 曲**。`kasaneru` や動画編集でそのまま差し込めるよう、すべて **統合ラウドネス −16 LUFS（TP −1.5 dBTP、2-pass リニア正規化）・48 kHz ステレオ・AAC 192 kbps** の `.m4a` に変換して格納している。

選定の経緯と全 28 候補の比較は [suno_bgm_candidates_20261123.md](../suno_bgm_candidates_20261123.md) を参照。なお、`#09`・`#10` の 4 曲は当初キャラクターテーマ案として制作したが、ユーザー方針によりキャラクター専用には固定せず、**動画の汎用 BGM** として整理している。

## 収録曲一覧

| ファイル | 雰囲気・推奨用途 | BPM / キー | 尺 | 元曲（Suno Clip ID） |
|---|---|---|---:|---|
| `bgm_gothic_toy_waltz.m4a` | 不気味可愛いゴシック・トイワルツ（奇妙な実験・不思議系・ダークコメディ） | 127.6 (3/4) / G minor | 2:09 (`129.12s`) | `#09-A` `5b14c688-4140-4c06-a38a-27739529d2c5` |
| `bgm_dark_electro_lab.m4a` | 暗黒エレクトロ・地下ラボ（秘密実験・怪しい企み・閉塞感のある裏工作） | 120.6 (4/4) / C minor | 2:10 (`129.96s`) | `#09-B3` `09c67f03-9c3b-4c5e-8bae-c1a2b223d5b6` |
| `bgm_baroque_harpsichord.m4a` | 優雅＆威厳バロック・チェンバロ（黒幕・重役・貴族・大仰な登場） | 107.4 / E minor | 2:14 (`134.40s`) | `#10-A2` `1f487f73-1fc1-47ee-ba61-36d6455f16e0` |
| `bgm_neoclassical_serious.m4a` | 冷徹ネオクラシカル（シリアス解説・ビジネス黒幕・リモート会議・緊張） | 98.0 / B minor | 2:15 (`134.80s`) | `#10-B3` `0514962b-e5ec-4a09-a3cc-449883237776` |
| `bgm_explainer_tech_lofi.m4a` | 洗練テック Lo-fi（技術解説・AI/開発紹介・落ち着いた掛け合い） | 110.0 / G minor | 2:15 (`134.68s`) | `#11-A` `f2310d6d-36cd-473b-b73b-6f6c3ad75c3a` |
| `bgm_news_breaking.m4a` | ゆめテレニュース緊急速報・報道特番（速報テロップ・ニュースコント） | 126.8 / C minor | 1:53 (`113.20s`) | `#12-A` `815bb38c-5252-4345-a69e-e7be7195bfd1` |
| `bgm_kaidan_psychological.m4a` | 深夜心理ホラー（怪談の語り・静かな不穏・後半エスカレーション） | スロー / C minor | 2:20 (`139.56s`) | `#13-A` `819c5215-5469-4236-9534-f6e3cc8a8274` |
| `bgm_kaidan_suspense.m4a` | 緊迫サスペンス調査（真相究明・不穏な追跡・検証パート） | 92.8 / D# minor | 2:15 (`135.20s`) | `#13-B` `71112f4c-2524-4723-a146-f2e5b83a3e2d` |
| `bgm_trailer_kaiju_epic.m4a` | 怪獣超大作トレーラー（映画予告・壮大CM・静動ブレイクのある導入） | 122.2 / D minor | 1:50 (`109.60s`) | `#14-A` `d2ea0be0-8e89-445f-9c5a-1442bef0a4d7` |

## 作り方・元ファイル

- 再エンコード: `python3 assets/audio/video_bgm/normalize_bgm.py`（[normalize_bgm.py](normalize_bgm.py)）
- 元 WAV（48 kHz ステレオ、Suno から直接ダウンロード）: `.local/video_bgm_20261129/`（Git 管理外。Pro Plan の月間ダウンロード枠を消費しているため削除しないこと）
- 全 9 曲とも `instrumental: true`・ボーカル混入ゼロを確認済み。

## クレジット・利用条件

- クレジット記載が必要な場合: `音楽: Suno（Pro Planで制作）`
- 利用条件は [Suno 利用規約](https://suno.com/terms) を正本とする。
