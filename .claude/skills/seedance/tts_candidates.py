#!/usr/bin/env python3
"""ボイスクローンキャラのセリフ音声を3エンジン（Irodori-TTS / VoxCPM2 / Qwen3-TTS）で候補生成し、自動チェックする。

セリフによって合うエンジンが変わるため、ボイスクローンのキャラ（VOICE_CAST.mdでIrodori-TTS配役のキャラ）は
毎回3エンジンの候補を作り、ユーザーが聴いて採用テイクを選ぶ（2026-10-30〜。VOICE_CAST.md参照）。

使い方:
  tts_candidates.py --line <出力ベース> <キャラ> "<セリフ>" [--line ...] [--speeds std,1.5] [--seed N] [--engines irodori,voxcpm2,qwen3]
  tts_candidates.py --jobs lines.tsv ...      # 1行1セリフ: 出力ベース<TAB>キャラ<TAB>セリフ

  出力ベースは拡張子なし（例: 03_SCRIPTS/44_xxx/clip1_line1_sobaya）。次の候補ができる:
    <ベース>_irodori_std.wav     … Irodori-TTS v4.1-Small の標準テイク（irodori_speak.sh の話速省略＝VOICE_CAST.mdの標準設定）
    <ベース>_irodori_<話速>x.wav … --speeds に倍率を書いたときの追加テイク（倍率ごとに1本）
    <ベース>_voxcpm2.wav         … VoxCPM2（話速指定なし・自然な速さ）
    <ベース>_qwen3.wav           … Qwen3-TTS 1.7B（話速指定なし・自然な速さ）
  キャラは 02_CHARACTERS/voice_refs.json のキー（Sobaya / Fukuchan / Yametaro / Yotan / Okayaman / Yumemin / Narrator。
  小文字・fukugyun も可）。参照音声・書き起こし・既定シードはこのJSONから取る。そば屋はチェック後にmonsterize加工する。

自動チェック（候補ごと。結果は出力先の tts_candidates.md / .json に追記される）:
  CER  … Whisper large-v3の書き起こしとセリフの文字誤り率。0.10超は読み間違い・語抜けの疑い
  SIM  … 参照音声との話者類似度（CAM++）。正常テイクは約0.6〜0.85、別キャラ同士は約0.4以下。0.5未満は別人の声になっている疑い
  無音 … 発話途中の0.7秒以上の無音（句読点の自然な間は0.6秒程度まで。倍率指定のIrodoriで出やすい。出たらシードを変える）
エンジンの設置: Irodori-TTSは ~/irodori_tts（irodori_speak.sh参照）、VoxCPM2/Qwen3は tts_engines_setup.sh。
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
CHAR_DIR = REPO / "02_CHARACTERS"
ENGINES_DIR = Path(os.environ.get("TTS_ENGINES_DIR", Path.home() / "tts_engines"))
VENV = {"voxcpm2": ENGINES_DIR / "voxcpm2/.venv/bin/python", "qwen3": ENGINES_DIR / "qwen3/.venv/bin/python"}
ALIASES = {"fukugyun": "Fukuchan", "narration": "Narrator"}
TRIM = ("silenceremove=start_periods=1:start_threshold=-40dB:start_silence=0.1,areverse,"
        "silenceremove=start_periods=1:start_threshold=-40dB:start_silence=0.2,areverse")
CER_NG, SIM_NG, GAP_SEC = 0.10, 0.50, 0.7  # 2026-10-30の比較36本で較正


def log(msg):
    print(msg, file=sys.stderr, flush=True)


def duration(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)],
                         capture_output=True, text=True, check=True).stdout
    return round(float(out.strip()), 2)


def mid_gaps(path):
    """先頭・末尾を除いた発話途中の無音区間（秒）"""
    err = subprocess.run(["ffmpeg", "-v", "info", "-i", str(path), "-af", f"silencedetect=noise=-40dB:d={GAP_SEC}",
                          "-f", "null", "-"], capture_output=True, text=True).stderr
    starts = [float(x) for x in re.findall(r"silence_start: ([\d.]+)", err)]
    ends = [float(x) for x in re.findall(r"silence_end: ([\d.]+)", err)]
    total = duration(path)
    return [round(e - s, 2) for s, e in zip(starts, ends) if s > 0.05 and e < total - 0.05]


def run_worker(engine, script, jobs):
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
        json.dump(jobs, f, ensure_ascii=False)
    env = dict(os.environ, PYTORCH_ENABLE_MPS_FALLBACK="1")
    p = subprocess.run([str(VENV[engine]), str(HERE / "tts_engines" / script), f.name],
                       stdout=subprocess.PIPE, stderr=sys.stderr, text=True, env=env)
    os.unlink(f.name)
    line = next((l for l in p.stdout.splitlines() if l.startswith("RESULT_JSON ")), None)
    if p.returncode != 0 or line is None:
        log(f"WARN: {script} が失敗しました（上のログ参照）")
        return []
    return json.loads(line[len("RESULT_JSON "):])


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--line", nargs=3, action="append", metavar=("OUT_BASE", "CHAR", "TEXT"), default=[])
    ap.add_argument("--jobs", help="TSV: 出力ベース<TAB>キャラ<TAB>セリフ")
    ap.add_argument("--speeds", default="std", help="Irodoriの話速倍率（カンマ区切りで複数可。stdは話速を省略した標準テイク。既定std）")
    ap.add_argument("--seed", type=int, help="全エンジン共通のシード（省略時はvoice_refs.jsonのキャラ既定値）")
    ap.add_argument("--engines", default="irodori,voxcpm2,qwen3")
    ap.add_argument("--no-check", action="store_true", help="自動チェック（Whisper・話者類似度）を省略する")
    a = ap.parse_args()

    refs = json.load(open(CHAR_DIR / "voice_refs.json"))
    keys = {k.lower(): k for k in refs if not k.startswith("_")}
    lines = [tuple(x) for x in a.line]
    if a.jobs:
        for row in open(a.jobs, encoding="utf-8"):
            if row.strip() and not row.startswith("#"):
                lines.append(tuple(row.rstrip("\n").split("\t", 2)))
    if not lines:
        ap.error("--line か --jobs でセリフを指定してください")
    for cmd in ("ffmpeg", "ffprobe"):
        if not shutil.which(cmd):
            sys.exit(f"ERROR: {cmd}が必要です（brew install ffmpeg）")

    engines = [e.strip() for e in a.engines.split(",") if e.strip()]
    for e in [e for e in engines if e in VENV and not VENV[e].exists()]:
        log(f"WARN: {e} が未設置のためスキップします（{HERE}/tts_engines_setup.sh でセットアップ）")
        engines.remove(e)

    jobs = []  # {base, char, text, ref_wav, ref_text, seed, monsterize}
    for base, char, text in lines:
        key = keys.get(ALIASES.get(char.lower(), char).lower())
        if not key:
            sys.exit(f"ERROR: voice_refs.json に無いキャラです: {char}（VOICEVOXのキャラは voicevox_speak.sh を使う）")
        r = refs[key]
        base = Path(base).resolve()
        base.parent.mkdir(parents=True, exist_ok=True)
        jobs.append(dict(base=base, char=key, text=text, ref_wav=str(CHAR_DIR / r["wav"]), ref_text=r["text"],
                         seed=a.seed if a.seed is not None else r["seed"], monsterize=r.get("monsterize", False)))

    cands = []  # {path, engine, job, params}
    if "irodori" in engines:
        for j in jobs:
            for sp in [s.strip() for s in a.speeds.split(",") if s.strip()]:
                std = sp == "std"  # 話速を渡さない＝irodori_speak.sh の標準設定（文字数別の生成尺倍率）
                out = f"{j['base']}_irodori_{'std' if std else sp + 'x'}.wav"
                p = subprocess.run([str(HERE / "irodori_speak.sh"), j["text"], out, j["ref_wav"], str(j["seed"])] + ([] if std else [sp]),
                                   stdout=subprocess.PIPE, stderr=sys.stderr, text=True)
                if p.returncode == 0:
                    m = re.search(r"model=([^,]+)", p.stdout)
                    cands.append(dict(path=out, engine="irodori", job=j,
                                      params=f"Irodori-TTS ({m.group(1) if m else '?'}, seed {j['seed']}, {'standard' if std else f'speed {sp}x'})"))
                else:
                    log(f"WARN: Irodori-TTSの生成に失敗しました: {out}")
    for engine, script, label in (("voxcpm2", "voxcpm2_worker.py", "VoxCPM2"), ("qwen3", "qwen3_worker.py", "Qwen3-TTS-1.7B")):
        if engine not in engines:
            continue
        wjobs = [dict(text=j["text"], ref_wav=j["ref_wav"], ref_text=j["ref_text"], seed=j["seed"],
                      out=f"{j['base']}_{engine}.wav") for j in jobs]
        done = {r["out"] for r in run_worker(engine, script, wjobs) if r.get("ok")}
        for j, w in zip(jobs, wjobs):
            if w["out"] not in done:
                log(f"WARN: {label}の生成に失敗しました: {w['out']}")
                continue
            tmp = w["out"][:-4] + ".trim.wav"  # irodori_speak.sh と同じ前後無音トリム
            if subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", w["out"], "-af", TRIM, tmp]).returncode == 0:
                os.replace(tmp, w["out"])
            cands.append(dict(path=w["out"], engine=engine, job=j, params=f"{label} (seed {j['seed']})"))

    checks = {}
    if cands and not a.no_check:
        log("INFO: 候補を自動チェックしています（Whisper large-v3・話者類似度）…")
        if VENV["qwen3"].exists():
            items = [dict(path=c["path"], text=c["job"]["text"], ref_wav=c["job"]["ref_wav"]) for c in cands]
            checks = {r["path"]: r for r in run_worker("qwen3", "check_worker.py", items)}
        else:
            log("WARN: 自動チェックには qwen3 エンジンが必要です（tts_engines_setup.sh）。チェックを省略します")

    rows = []
    for c in cands:
        if c["job"]["monsterize"]:  # 類似度は加工前の声で測り、成果物は加工後にする
            subprocess.run([str(HERE / "sobaya_monsterize.sh"), c["path"]], check=True, stdout=subprocess.DEVNULL)
            c["params"] += " + monsterize"
        ck = checks.get(c["path"], {})
        gaps = mid_gaps(c["path"])
        flags = []
        if ck.get("cer", 0) > CER_NG:
            flags.append("読みNG?")
        if "sim" in ck and ck["sim"] < SIM_NG:
            flags.append("声ズレ?")
        if gaps:
            flags.append("途中無音" + "/".join(f"{g}s" for g in gaps))
        rows.append(dict(file=os.path.relpath(c["path"], REPO), char=c["job"]["char"], text=c["job"]["text"],
                         voice=c["params"], dur=duration(c["path"]), cer=ck.get("cer"), sim=ck.get("sim"),
                         asr=ck.get("asr"), flags=flags))

    # 出力先ディレクトリごとに tts_candidates.json / .md を更新する（同じファイルの行は上書き）
    for d in sorted({Path(REPO / r["file"]).parent for r in rows}):
        jpath = d / "tts_candidates.json"
        table = json.load(open(jpath)) if jpath.exists() else {}
        for r in rows:
            if Path(REPO / r["file"]).parent == d:
                table[Path(r["file"]).name] = r
        json.dump(table, open(jpath, "w"), ensure_ascii=False, indent=1)
        md = ["# TTS候補（tts_candidates.py の自動生成。採用テイクを決めたら不採用の候補ファイルと一緒に削除してよい）", "",
              f"CER>{CER_NG}=読みNG? / SIM<{SIM_NG}=声ズレ? / 途中無音={GAP_SEC}秒以上。最終判断は耳で行う。", "",
              "| File | Character | Line | Voice | Duration | CER | SIM | 聞き取り | Flags |", "|---|---|---|---|---|---|---|---|---|"]
        for name in sorted(table):
            r = table[name]
            md.append(f"| {name} | {r['char']} | {r['text']} | {r['voice']} | {r['dur']}s | {r['cer']} | {r['sim']} | "
                      f"{r['asr'] or ''} | {' '.join(r['flags']) or 'OK'} |")
        (d / "tts_candidates.md").write_text("\n".join(md) + "\n", encoding="utf-8")

    for r in rows:
        print(f"{'OK  ' if not r['flags'] else 'FLAG'} {r['file']} ({r['dur']}s, {r['voice']}, CER {r['cer']}, SIM {r['sim']})"
              f"{' ' + ' '.join(r['flags']) if r['flags'] else ''}")
    if not rows:
        sys.exit("ERROR: 候補を1本も生成できませんでした")


if __name__ == "__main__":
    main()
