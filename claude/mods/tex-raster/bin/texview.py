#!/usr/bin/env python3
"""texcells.py が書き出した式の一覧（latest*.json）を見張り、数式の PNG を端末に画像として描く。

tmux のペインで動かす前提。画像は iTerm2 のインライン画像（WezTerm が対応）で送り、
tmux の中では passthrough で包む（このペインだけ allow-passthrough を on にする）。

  texview.py [--dir DIR] [--manifest NAME] [--row-pt PT]
  キー: r 描き直し / q 終了
"""
import argparse
import base64
import fcntl
import json
import math
import os
import select
import signal
import struct
import subprocess
import sys
import termios
import time
import tty

ESC = "\x1b"


def cell_aspect():
    """セルの縦横比（高さ/幅）。端末がピクセル寸法を返さなければ 2.1 とみなす。"""
    try:
        rows, cols, xpx, ypx = struct.unpack("HHHH", fcntl.ioctl(sys.stdout, termios.TIOCGWINSZ, b"\0" * 8))
        if xpx and ypx:
            return (ypx / rows) / (xpx / cols)
    except OSError:
        pass
    return 2.1


def pane_origin():
    """このペインの左上が、外側の端末の何行目・何列目か（0 始まり）。"""
    if not os.environ.get("TMUX"):
        return 0, 0
    target = ["-t", os.environ["TMUX_PANE"]] if os.environ.get("TMUX_PANE") else []
    r = subprocess.run(["tmux", "display", "-p", *target, "#{pane_top} #{pane_left} #{status} #{status-position}"],
                       capture_output=True, text=True)
    try:
        top, left, status, position = r.stdout.split()
        lines = 0 if status == "off" else (int(status) if status.isdigit() else 1)
        return int(top) + (lines if position == "top" else 0), int(left)
    except ValueError:
        return 0, 0


def image_seq(data, row, col, cols, rows):
    """外側の端末の (row, col) に、cols x rows セルの枠へ縦横比を保って画像を置く。

    tmux は passthrough の中身をそのまま外へ流すだけで、カーソルをこのペインへ
    動かしてくれない。なので位置決めも中身に含め、前後でカーソルを保存・復元する。
    """
    b64 = base64.b64encode(data).decode()
    seq = (f"{ESC}7{ESC}[{row + 1};{col + 1}H"
           f"{ESC}]1337;File=inline=1;size={len(data)};width={cols};height={rows};"
           f"preserveAspectRatio=1;doNotMoveCursor=1:{b64}\a{ESC}8")
    if os.environ.get("TMUX"):
        seq = f"{ESC}Ptmux;" + seq.replace(ESC, ESC + ESC) + f"{ESC}\\"
    return seq


def layout(entry, dpi, row_pt, aspect, max_cols):
    """1行を row_pt ポイントとして、式の PNG が何セル分になるかを決める。"""
    px_per_row = dpi / 72 * row_pt
    rows = max(1, math.ceil(entry["height"] / px_per_row))
    cols = max(1, math.ceil(entry["width"] / (px_per_row / aspect)))
    if cols > max_cols:
        rows = max(1, math.ceil(rows * max_cols / cols))
        cols = max_cols
    return cols, rows


def draw(manifest_path, row_pt):
    """文字（見出しと番号）を先に描き、そのあと画像を絶対位置に重ねる。"""
    width, height = os.get_terminal_size()
    lines = [""] * height
    placements = []                                 # (ペイン内の行, 列, PNG, 幅, 高さ)
    try:
        with open(manifest_path) as fh:
            manifest = json.load(fh)
    except (OSError, ValueError):
        manifest = None

    lines[0] = f"{ESC}[2m TeX  {time.strftime('%H:%M:%S')}   r: 描き直し  q: 終了{ESC}[0m"
    formulas = (manifest or {}).get("formulas") or []
    if not formulas and height > 2:
        lines[2] = f"{ESC}[2m 返答に display math（$$…$$）があると、ここに表示されます{ESC}[0m"

    aspect = cell_aspect()
    row = 1
    for n, entry in enumerate(formulas, 1):
        label = f"{ESC}[2m({n}){ESC}[0m"
        rest = f"{ESC}[2m … 残り {len(formulas) - n + 1} 式{ESC}[0m"
        row += 1                                    # 式の間の空行
        if "error" in entry:
            if row + 2 > height:
                lines[min(row, height - 1)] = rest
                break
            lines[row] = f"{label} {ESC}[31mTeX エラー:{ESC}[0m {entry['error']}"
            lines[row + 1] = f"    {entry['tex'][:width - 6]}"
            row += 2
            continue

        cols, rows = layout(entry, manifest["dpi"], row_pt, aspect, width - 6)
        if row + rows > height:                     # スクロールすると tmux が画像を消すので収まる分だけ
            lines[min(row, height - 1)] = rest
            break
        try:
            with open(entry["png"], "rb") as fh:
                placements.append((row, 4, fh.read(), cols, rows))
        except OSError:
            continue
        lines[row + rows // 2] = label
        row += rows

    sys.stdout.write(f"{ESC}[H{ESC}[2J" + "\n".join(lines))
    sys.stdout.flush()
    time.sleep(0.05)                                # tmux が文字を描き終えてから画像を重ねる

    top, left = pane_origin()
    sys.stdout.write("".join(image_seq(data, top + r, left + c, cols, rows)
                             for r, c, data, cols, rows in placements))
    sys.stdout.flush()


def mtime_of(path):
    try:
        return os.stat(path).st_mtime_ns
    except OSError:
        return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", default=os.path.expanduser("~/.cache/claude-tex-raster/pane"))
    ap.add_argument("--manifest", default="latest.json", help="--dir の中の、式の一覧のファイル名")
    ap.add_argument("--row-pt", type=float, default=6.0, help="1行を何ポイントとみなすか（小さいほど大きく描く）")
    args = ap.parse_args()
    manifest_path = os.path.join(args.dir, args.manifest)
    redraw_path = os.path.join(args.dir, "redraw")

    if os.environ.get("TMUX"):
        target = ["-t", os.environ["TMUX_PANE"]] if os.environ.get("TMUX_PANE") else []
        subprocess.run(["tmux", "set", "-p", *target, "allow-passthrough", "on"], check=False)
        subprocess.run(["tmux", "select-pane", *target, "-T", "TeX"], check=False)
        # tmux set は全端末の画面を描き直させ、他のウィンドウに出ている画像も消してしまう。
        # このファイルの時刻を変えて、他の texview.py にも描き直させる
        os.makedirs(args.dir, exist_ok=True)
        with open(redraw_path, "w"):
            os.utime(redraw_path)

    fd = sys.stdin.fileno()
    saved = termios.tcgetattr(fd)
    tty.setcbreak(fd)
    sys.stdout.write(f"{ESC}[?25l")
    resized = [True]
    signal.signal(signal.SIGWINCH, lambda *_: resized.__setitem__(0, True))

    last_mtime = None
    try:
        while True:
            mtime = mtime_of(manifest_path), mtime_of(redraw_path)
            if resized[0] or mtime != last_mtime:
                resized[0] = False
                last_mtime = mtime
                draw(manifest_path, args.row_pt)
            try:
                ready, _, _ = select.select([sys.stdin], [], [], 0.3)
            except InterruptedError:
                continue
            if ready:
                key = sys.stdin.read(1)
                if key == "q":
                    break
                if key == "r":
                    resized[0] = True
    except KeyboardInterrupt:
        pass
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, saved)
        sys.stdout.write(f"{ESC}[H{ESC}[2J{ESC}[?25h")
        sys.stdout.flush()


if __name__ == "__main__":
    main()
