#!/usr/bin/env python3
"""TeX の数式を組版し、ターミナルの文字セル（ブロック文字＋24bit色）か PNG にする。

"output": "png" のときは、式ごとの PNG と式の一覧（"manifest"、
既定は latest.json）を "dir" に書き出す（texview.py が表示する）。

stdin:  {"formulas": [...], "maxColumns": 100, "scale": 1.0, "mode": "transparent"|"card",
         "ink": "#cdd6f4", "bg": "#1e1e2e", "cacheDir": "..."}
stdout: {"results": [{"ok": true, "columns": c, "rows": r, "cells": "<base64>"}
                     | {"ok": false, "error": "..."}]}

cells は Claude Code の Raster 要素の形式: 行優先、セルごとに little-endian u32 の
[コードポイント, 前景色, 背景色]。色は 0x00RRGGBB、0x01000000 は端末の既定色。
"""
import base64
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

VERSION = 1
CELL_W, CELL_H = 8, 16          # 1セルを何サブピクセルで標本化するか
BASE_DPI = 240                  # scale=1 のときの解像度（10pt の文字 ≒ 2行強）
DEFAULT_COLOR = 0x01000000
MAX_ROWS = 200                  # Raster は 256 行まで
PNG_DPI = 360                   # 右ペイン用 PNG の解像度

PREAMBLE = r"""\documentclass[10pt]{article}
\usepackage{amsmath,amssymb,amsfonts,bm}
\usepackage[active,tightpage]{preview}
\usepackage{CJKutf8}  % \text{} の中の日本語を組版する
\AtBeginDocument{\begin{CJK}{UTF8}{min}}
\AtEndDocument{\end{CJK}}
\setlength\PreviewBorder{1pt}
\pagestyle{empty}
\begin{document}
"""

ENV_TO_INNER = {
    "align": "aligned", "align*": "aligned",
    "gather": "gathered", "gather*": "gathered",
    "multline": "gathered", "multline*": "gathered",
    "flalign": "aligned", "flalign*": "aligned",
    "eqnarray": "aligned", "eqnarray*": "aligned",
    "equation": None, "equation*": None,
}


def to_math_body(src: str) -> str:
    """display math の中身を、$\\displaystyle ...$ に入れられる形にする。"""
    s = src.strip()
    m = re.fullmatch(r"\\begin\{([a-z]+\*?)\}(.*)\\end\{\1\}", s, re.S)
    if m and m.group(1) in ENV_TO_INNER:
        inner = ENV_TO_INNER[m.group(1)]
        body = re.sub(r"\\(label|tag)\{[^}]*\}", "", m.group(2))
        body = body.replace("\\nonumber", "").replace("\\notag", "")
        s = body if inner is None else f"\\begin{{{inner}}}{body}\\end{{{inner}}}"
    return s


def tex_document(bodies):
    pages = "".join(f"\\begin{{preview}}$\\displaystyle {b}$\\end{{preview}}\n\\newpage\n"
                    for b in bodies)
    return PREAMBLE + pages + "\\end{document}\n"


def run_tex(bodies, dpi, workdir):
    """全式を1文書で組版し、ページごとの濃度画像 (0..1) を返す。失敗時は None。"""
    tex = os.path.join(workdir, "f.tex")
    with open(tex, "w") as fh:
        fh.write(tex_document(bodies))
    r = subprocess.run(["pdflatex", "-interaction=nonstopmode", "-halt-on-error",
                        "-no-shell-escape", "f.tex"],
                       cwd=workdir, capture_output=True, text=True, timeout=60)
    if r.returncode != 0:
        err = [l for l in r.stdout.splitlines() if l.startswith("!")]
        return None, (err[0] if err else "pdflatex failed")
    for f in os.listdir(workdir):
        if f.startswith("p-"):
            os.remove(os.path.join(workdir, f))
    subprocess.run(["gs", "-q", "-dSAFER", "-dBATCH", "-dNOPAUSE", "-sDEVICE=pnggray",
                    f"-r{dpi}", "-dTextAlphaBits=4", "-dGraphicsAlphaBits=4",
                    "-o", os.path.join(workdir, "p-%03d.png"), os.path.join(workdir, "f.pdf")],
                   check=True, capture_output=True, timeout=60)
    imgs = []
    for i in range(len(bodies)):
        g = np.asarray(Image.open(os.path.join(workdir, f"p-{i + 1:03d}.png")).convert("L"),
                       dtype=np.float32)
        imgs.append(1.0 - g / 255.0)
    return imgs, None


def trim(cov):
    ys, xs = np.nonzero(cov > 0.02)
    if len(ys) == 0:
        return cov[:1, :1]
    return cov[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


# --- グリフの形（8x16 のマスク） -------------------------------------------------
def build_masks():
    W, H = CELL_W, CELL_H
    glyphs = {}

    def rect(x0, y0, x1, y1):
        m = np.zeros((H, W), bool)
        m[y0:y1, x0:x1] = True
        return m

    glyphs[0x20] = rect(0, 0, 0, 0)
    glyphs[0x2588] = rect(0, 0, W, H)
    for k in range(1, 8):                                   # ▁▂▃▄▅▆▇ 下からk/8
        glyphs[0x2580 + k] = rect(0, H - H * k // 8, W, H)
    glyphs[0x2580] = rect(0, 0, W, H // 2)                  # ▀
    glyphs[0x2594] = rect(0, 0, W, H // 8)                  # ▔
    for k in range(1, 8):                                   # ▉▊▋▌▍▎▏ 左からk/8
        glyphs[0x2590 - k] = rect(0, 0, W * k // 8, H)
    glyphs[0x2590] = rect(W // 2, 0, W, H)                  # ▐
    glyphs[0x2595] = rect(W - W // 8, 0, W, H)              # ▕
    q = {"ul": rect(0, 0, W // 2, H // 2), "ur": rect(W // 2, 0, W, H // 2),
         "ll": rect(0, H // 2, W // 2, H), "lr": rect(W // 2, H // 2, W, H)}
    quads = {0x2596: ["ll"], 0x2597: ["lr"], 0x2598: ["ul"], 0x2599: ["ul", "ll", "lr"],
             0x259A: ["ul", "lr"], 0x259B: ["ul", "ur", "ll"], 0x259C: ["ul", "ur", "lr"],
             0x259D: ["ur"], 0x259E: ["ur", "ll"], 0x259F: ["ur", "ll", "lr"]}
    for cp, parts in quads.items():
        glyphs[cp] = np.logical_or.reduce([q[p] for p in parts])
    cps = np.array(list(glyphs.keys()), dtype=np.uint32)
    masks = np.stack([glyphs[c].reshape(-1) for c in cps]).astype(np.float32)
    return cps, masks


CPS, MASKS = build_masks()


def hex_rgb(s):
    s = s.lstrip("#")
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32)


def pack(rgb):
    rgb = np.clip(np.rint(rgb), 0, 255).astype(np.uint32)
    return (rgb[..., 0] << 16) | (rgb[..., 1] << 8) | rgb[..., 2]


def to_cells(cov, mode, ink, bg):
    """濃度画像を、セルごとに最も誤差の小さいグリフと2色に当てはめる。"""
    h, w = cov.shape
    rows, cols = -(-h // CELL_H), -(-w // CELL_W)
    pad = np.zeros((rows * CELL_H, cols * CELL_W), np.float32)
    oy, ox = (rows * CELL_H - h) // 2, (cols * CELL_W - w) // 2
    pad[oy:oy + h, ox:ox + w] = cov
    # 細い線が薄くなりすぎないよう少し濃くする
    pad = np.clip(pad, 0, 1) ** 0.75
    C = pad.reshape(rows, CELL_H, cols, CELL_W).transpose(0, 2, 1, 3).reshape(rows * cols, -1)
    n1 = MASKS.sum(1)                      # (M,)
    n0 = MASKS.shape[1] - n1
    S1 = C @ MASKS.T                       # (N, M) マスク内の濃度和
    S0 = C.sum(1, keepdims=True) - S1
    with np.errstate(divide="ignore", invalid="ignore"):
        t1 = np.where(n1 > 0, S1 ** 2 / np.maximum(n1, 1), 0)
        t0 = np.where(n0 > 0, S0 ** 2 / np.maximum(n0, 1), 0)
    if mode == "card":
        score = t1 + t0                    # 前景・背景とも自由
    else:
        score = t1                         # 背景は端末の既定色（濃度0）に固定
        score[:, n1 == 0] = 0
    best = score.argmax(1)
    idx = np.arange(len(best))
    f = np.clip(S1[idx, best] / np.maximum(n1[best], 1), 0, 1)
    b = np.clip(S0[idx, best] / np.maximum(n0[best], 1), 0, 1)
    cp = CPS[best].copy()
    fg = pack(bg + (ink - bg) * f[:, None])
    if mode == "card":
        bgc = pack(bg + (ink - bg) * b[:, None])
    else:
        bgc = np.full(len(best), DEFAULT_COLOR, np.uint32)
        empty = (n1[best] == 0) | (f < 0.04)
        cp[empty] = 0x20
        fg[empty] = DEFAULT_COLOR
    words = np.stack([cp, fg.astype(np.uint32), bgc.astype(np.uint32)], 1).astype("<u4")
    return cols, rows, base64.b64encode(words.tobytes()).decode()


def fit(cov, max_cols, max_rows=MAX_ROWS):
    """幅 max_cols セル・高さ max_rows 行に収まるよう縮小する。"""
    h, w = cov.shape
    s = min(1.0, max_cols * CELL_W / w, max_rows * CELL_H / h)
    if s >= 1.0:
        return cov
    im = Image.fromarray((cov * 255).astype(np.uint8))
    im = im.resize((max(1, round(w * s)), max(1, round(h * s))), Image.LANCZOS)
    return np.asarray(im, np.float32) / 255.0


def typeset_all(bodies, dpi):
    """式ごとの濃度画像を返す。組版できなかった式はエラーの文字列になる。"""
    with tempfile.TemporaryDirectory(prefix="texcells-") as wd:
        imgs, _ = run_tex(bodies, dpi, wd)
        if imgs is None:                           # 1つずつ組版して壊れた式を特定する
            imgs = []
            for b in bodies:
                one, e = run_tex([b], dpi, wd)
                imgs.append(one[0] if one else e)
    return imgs


def write_pngs(req):
    """右ペインの表示用に式ごとの PNG を書き出し、式の一覧を差し替える。"""
    formulas = req["formulas"]
    mode = req.get("mode", "transparent")
    ink, bg = hex_rgb(req.get("ink", "#cdd6f4")), hex_rgb(req.get("bg", "#1e1e2e"))
    out_dir = req.get("dir") or os.path.expanduser("~/.cache/claude-tex-raster/pane")
    os.makedirs(out_dir, exist_ok=True)

    def path_of(f):
        k = json.dumps([VERSION, f, PNG_DPI, mode, req.get("ink"), req.get("bg")])
        return os.path.join(out_dir, hashlib.sha256(k.encode()).hexdigest()[:24] + ".png")

    errors = {}
    todo = [f for f in dict.fromkeys(formulas) if not os.path.exists(path_of(f))]
    if todo:
        for f, img in zip(todo, typeset_all([to_math_body(f) for f in todo], PNG_DPI)):
            if isinstance(img, str):
                errors[f] = img
                continue
            cov = np.pad(trim(img), 6)
            rgba = np.zeros(cov.shape + (4,), np.uint8)
            if mode == "card":
                rgba[..., :3] = np.rint(bg + (ink - bg) * cov[..., None])
                rgba[..., 3] = 255
            else:
                rgba[..., :3] = ink
                rgba[..., 3] = np.rint(np.clip(cov, 0, 1) * 255)
            Image.fromarray(rgba, "RGBA").save(path_of(f))

    entries = []
    for f in formulas:
        p = path_of(f)
        if f in errors or not os.path.exists(p):
            entries.append({"tex": f, "error": errors.get(f, "not rendered")})
        else:
            w, h = Image.open(p).size
            entries.append({"tex": f, "png": p, "width": w, "height": h})

    manifest = json.dumps({"dpi": PNG_DPI, "formulas": entries}, ensure_ascii=False)
    latest = os.path.join(out_dir, req.get("manifest") or "latest.json")
    try:
        with open(latest) as fh:
            unchanged = fh.read() == manifest
    except OSError:
        unchanged = False
    if not unchanged:                              # 同じ内容なら書かない（表示側が描き直さない）
        tmp = latest + ".tmp"
        with open(tmp, "w") as fh:
            fh.write(manifest)
        os.replace(tmp, latest)
    json.dump({"ok": True, "count": len(entries), "errors": len(errors)}, sys.stdout)


def main():
    req = json.load(sys.stdin)
    if req.get("output") == "png":
        write_pngs(req)
        return

    formulas = req["formulas"]
    max_cols = max(1, min(512, int(req.get("maxColumns", 100))))
    scale = float(req.get("scale", 2.5))
    mode = req.get("mode", "transparent")
    ink, bg = hex_rgb(req.get("ink", "#cdd6f4")), hex_rgb(req.get("bg", "#1e1e2e"))
    cache_dir = req.get("cacheDir") or os.path.expanduser("~/.cache/claude-tex-raster")
    os.makedirs(cache_dir, exist_ok=True)
    dpi = round(BASE_DPI * scale)

    def key(f):
        k = json.dumps([VERSION, f, max_cols, scale, mode, req.get("ink"), req.get("bg")])
        return os.path.join(cache_dir, hashlib.sha256(k.encode()).hexdigest() + ".json")

    results = [None] * len(formulas)
    todo = []
    for i, f in enumerate(formulas):
        p = key(f)
        if os.path.exists(p):
            with open(p) as fh:
                results[i] = json.load(fh)
        else:
            todo.append(i)

    if todo:
        imgs = typeset_all([to_math_body(formulas[i]) for i in todo], dpi)
        for i, img in zip(todo, imgs):
            if isinstance(img, str):
                results[i] = {"ok": False, "error": img}
                continue
            cols, rows, cells = to_cells(fit(trim(img), max_cols), mode, ink, bg)
            results[i] = {"ok": True, "columns": cols, "rows": rows, "cells": cells}
            with open(key(formulas[i]), "w") as fh:
                json.dump(results[i], fh)

    json.dump({"results": results}, sys.stdout)


if __name__ == "__main__":
    main()
