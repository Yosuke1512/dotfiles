"""GlazeWM などが WSLg のウィンドウを動かしたとき、Linux 側（X11）の窓を同じ位置に動かす。

WSLg のウィンドウを Windows 側で動かしても（SetWindowPos など）、Linux 側の Weston には伝わらない。
Weston は窓が元の位置にあると思ったままなので、マウスの位置がずれる。逆に X11 の窓を動かすと、
Weston が Windows 側の窓も同じ位置に動かす。そこで watch_wslg.ps1 で Windows 側の位置を調べ、
X11 の窓をそこへ動かして両者を合わせる。Wayland で動いているアプリの窓は合わせられない。

bin/watch_wslg.sh から起動する。Windows のディスプレイのスケールは 100% を前提にしている。
"""

import base64
import ctypes
import os
import signal
import subprocess
import sys
import time
from ctypes import POINTER, byref, c_char_p, c_int, c_long, c_ubyte, c_uint, c_ulong, c_void_p

# Weston のテーマの影の幅。X11 で窓の位置を指定すると、影を除いた枠の左上がその位置に来る
MARGIN = 32
# 位置を指定してから X11 の枠に反映されるまで待つ時間（秒）。この間変化しなければ反映されたとみなす
SETTLE_TIMEOUT = 0.5
SETTLE_QUIET = 0.05
# 位置が合わないときに指定し直す回数と、直す量の上限（テーマの影の幅の違いを吸収するためのもの）
MAX_TRIES = 3
MAX_CORRECTION = 100
# 合わせきれなかった窓を、同じ位置のまま試し直すまでの時間（秒）
RETRY_INTERVAL = 10
# 合わせたあと、Weston が途中の状態を Windows 側に送ってくることがある時間（秒）
TRANSIENT_WINDOW = 2

Window = c_ulong
Atom = c_ulong
XA_WM_NAME = 39

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.argtypes = [c_char_p]
x11.XOpenDisplay.restype = c_void_p
x11.XDefaultRootWindow.argtypes = [c_void_p]
x11.XDefaultRootWindow.restype = Window
x11.XInternAtom.argtypes = [c_void_p, c_char_p, c_int]
x11.XInternAtom.restype = Atom
x11.XQueryTree.argtypes = [c_void_p, Window, POINTER(Window), POINTER(Window), POINTER(POINTER(Window)), POINTER(c_uint)]
x11.XGetGeometry.argtypes = [c_void_p, Window, POINTER(Window), POINTER(c_int), POINTER(c_int),
                             POINTER(c_uint), POINTER(c_uint), POINTER(c_uint), POINTER(c_uint)]
x11.XTranslateCoordinates.argtypes = [c_void_p, Window, Window, c_int, c_int, POINTER(c_int), POINTER(c_int), POINTER(Window)]
x11.XGetWindowProperty.argtypes = [c_void_p, Window, Atom, c_long, c_long, c_int, Atom, POINTER(Atom), POINTER(c_int),
                                   POINTER(c_ulong), POINTER(c_ulong), POINTER(POINTER(c_ubyte))]
x11.XMoveWindow.argtypes = [c_void_p, Window, c_int, c_int]
x11.XResizeWindow.argtypes = [c_void_p, Window, c_uint, c_uint]
x11.XSync.argtypes = [c_void_p, c_int]
x11.XFree.argtypes = [c_void_p]
ErrorHandler = ctypes.CFUNCTYPE(c_int, c_void_p, c_void_p)
x11.XSetErrorHandler.argtypes = [ErrorHandler]
x11.XSetErrorHandler.restype = c_void_p


def log(message):
    print(f"{time.strftime('%Y-%m-%d %H:%M:%S')} - {message}", flush=True)


class X11:
    def __init__(self):
        self.display = x11.XOpenDisplay(None)
        if not self.display:
            sys.exit(f"エラー: X11 のディスプレイ（DISPLAY={os.environ.get('DISPLAY', '')}）に接続できません")
        self.root = x11.XDefaultRootWindow(self.display)
        self.net_wm_name = x11.XInternAtom(self.display, b"_NET_WM_NAME", False)
        self.utf8_string = x11.XInternAtom(self.display, b"UTF8_STRING", False)
        # 窓はいつ閉じられるか分からないので、窓がないなどのエラーは無視する（既定ではプロセスが終了する）
        self._ignore_errors = ErrorHandler(lambda display, event: 0)
        x11.XSetErrorHandler(self._ignore_errors)

    def tree(self, window):
        """(親, 子の一覧) を返す。窓がなければ (None, [])"""
        root, parent, children, count = Window(), Window(), POINTER(Window)(), c_uint()
        if not x11.XQueryTree(self.display, window, byref(root), byref(parent), byref(children), byref(count)):
            return None, []
        result = [children[i] for i in range(count.value)]
        if children:
            x11.XFree(children)
        return parent.value, result

    def geometry(self, window):
        """ルートを原点にした (x, y, 幅, 高さ) を返す。窓がなければ None"""
        root, x, y, width, height, border, depth = Window(), c_int(), c_int(), c_uint(), c_uint(), c_uint(), c_uint()
        if not x11.XGetGeometry(self.display, window, byref(root), byref(x), byref(y),
                                byref(width), byref(height), byref(border), byref(depth)):
            return None
        child = Window()
        if not x11.XTranslateCoordinates(self.display, window, self.root, 0, 0, byref(x), byref(y), byref(child)):
            return None
        return x.value, y.value, width.value, height.value

    def name(self, window):
        for atom, kind in ((self.net_wm_name, self.utf8_string), (XA_WM_NAME, 0)):
            actual, fmt, count, after, data = Atom(), c_int(), c_ulong(), c_ulong(), POINTER(c_ubyte)()
            if x11.XGetWindowProperty(self.display, window, atom, 0, 1024, False, kind, byref(actual), byref(fmt),
                                      byref(count), byref(after), byref(data)) != 0 or not data:
                continue
            try:
                if fmt.value == 8 and count.value:
                    return ctypes.string_at(data, count.value).decode("utf-8", "replace")
            finally:
                x11.XFree(data)
        return ""

    def clients(self):
        """Weston が枠を付けた窓の (中身, 枠) の一覧"""
        _, frames = self.tree(self.root)
        return [(client, frame) for frame in frames for client in self.tree(frame)[1]]

    def move(self, window, x, y):
        x11.XMoveWindow(self.display, window, x, y)
        x11.XSync(self.display, False)

    def resize(self, window, width, height):
        x11.XResizeWindow(self.display, window, max(1, width), max(1, height))
        x11.XSync(self.display, False)


class Syncer:
    def __init__(self, x, distro):
        self.x = x
        # Windows 側のタイトルは、末尾にディストリビューションの名前が付く
        self.suffix = f" ({distro})" if distro else ""
        self.clients = {}    # hwnd -> X11 の窓
        self.offsets = {}    # X11 の窓 -> 位置の指定と枠の位置の差
        self.given_up = {}   # hwnd -> (合わせきれなかった位置, 時刻)（同じ位置ではしばらく試し直さない）
        self.synced = {}     # hwnd -> (合わせる前の枠, 合わせたあとの枠, 時刻)

    def forget(self, hwnd):
        self.clients.pop(hwnd, None)
        self.given_up.pop(hwnd, None)
        self.synced.pop(hwnd, None)

    def is_transient(self, hwnd, frame_geom, target):
        """合わせた直後に Weston が Windows 側に送ってきた、途中の状態かどうか"""
        # Weston は X11 の窓の位置と大きさを変えると、Windows 側の窓を「新しい位置と古い大きさ」などの
        # 途中の状態にしてから、最後の状態にすることがある。途中の状態を GlazeWM が動かした位置と
        # 取り違えて合わせると、その状態のまま固まってしまう
        synced = self.synced.get(hwnd)
        if not synced or time.monotonic() - synced[2] > TRANSIENT_WINDOW or frame_geom != synced[1]:
            return False
        before, after = synced[0], synced[1]
        return target in ((*after[:2], *before[2:]), (*before[:2], *after[2:]))

    def find_client(self, hwnd, title, target):
        client = self.clients.get(hwnd)
        if client is not None and self.x.geometry(client) is not None:
            return client
        if self.suffix and title.endswith(self.suffix):
            title = title[:-len(self.suffix)]
        if not title:
            return None
        taken = set(self.clients.values())
        candidates = [(c, f) for c, f in self.x.clients() if c not in taken and self.x.name(c) == title]
        if not candidates:
            return None
        # 同じタイトルの窓が複数あるときは、まだ動かされていない（位置が Windows 側と同じ）ものを選ぶ
        client = next((c for c, f in candidates if self.x.geometry(f) == target), candidates[0][0])
        self.clients[hwnd] = client
        return client

    def wait_settle(self, window, before):
        """指定が反映されて枠が落ち着くのを待ち、そのときの位置と大きさを返す。変わらなければ None"""
        # Weston は大きさと位置を別々に反映することがあるので、最初の変化ではなく、変化が止まるまで待つ
        deadline = time.monotonic() + SETTLE_TIMEOUT
        last, changed_at = before, None
        while time.monotonic() < deadline:
            time.sleep(0.01)
            now = self.x.geometry(window)
            if now != last:
                last, changed_at = now, time.monotonic()
            elif changed_at is not None and time.monotonic() - changed_at >= SETTLE_QUIET:
                break
        return None if changed_at is None else last

    def sync(self, hwnd, title, target):
        """target は X11 の座標での、Windows 側の窓の (x, y, 幅, 高さ)"""
        client = self.find_client(hwnd, title, target)
        if client is None:
            return
        frame, _ = self.x.tree(client)
        if frame is None or frame == self.x.root:
            return
        frame_geom, client_geom = self.x.geometry(frame), self.x.geometry(client)
        if frame_geom is None or client_geom is None:
            return
        if frame_geom == target or self.is_transient(hwnd, frame_geom, target):
            return
        gave_up = self.given_up.get(hwnd)
        if gave_up and gave_up[0] == target and time.monotonic() - gave_up[1] < RETRY_INTERVAL:
            return

        before = frame_geom
        # 位置と大きさを一度に変えると、モニターをまたぐときなどに、Weston が新しい大きさを Windows 側に
        # 伝えないことがある。大きさを変えて落ち着いてから位置を変える
        if frame_geom[2:] != target[2:]:
            # 指定するのは中身の大きさなので、枠との差（タイトルバーと影）を引く
            self.x.resize(client, target[2] - (frame_geom[2] - client_geom[2]), target[3] - (frame_geom[3] - client_geom[3]))
            frame_geom = self.wait_settle(frame, frame_geom) or frame_geom
        kx, ky = self.offsets.get(client, (MARGIN, MARGIN))
        for _ in range(MAX_TRIES):
            if frame_geom[:2] == target[:2]:
                break
            self.x.move(client, target[0] + kx, target[1] + ky)
            moved = self.wait_settle(frame, frame_geom)
            if moved is None:
                break
            frame_geom = moved
            # 位置が少しずれたら、ずれた分だけ指定を直す（テーマの影の幅が違うときなど）
            dx, dy = target[0] - frame_geom[0], target[1] - frame_geom[1]
            if abs(dx) > MAX_CORRECTION or abs(dy) > MAX_CORRECTION:
                break
            kx, ky = kx + dx, ky + dy
        self.offsets[client] = (kx, ky)
        self.synced[hwnd] = (before, frame_geom, time.monotonic())

        if frame_geom == target:
            self.given_up.pop(hwnd, None)
            log(f"合わせました: {title} -> {target}")
        else:
            self.given_up[hwnd] = (target, time.monotonic())
            log(f"合わせきれませんでした: {title} -> {target}（X11 の枠は {frame_geom}）")


def main():
    with open(os.path.join(os.path.dirname(os.path.realpath(__file__)), "watch_wslg.ps1"), encoding="utf-8") as f:
        script = f.read()
    syncer = Syncer(X11(), os.environ.get("WSL_DISTRO_NAME", ""))

    # Windows PowerShell 5.1 は BOM のない .ps1 を Shift_JIS として読み、日本語のコメントが化けるので、
    # ファイルを渡さず、UTF-16 の base64 にして -EncodedCommand で渡す
    # 標準入力はつないだままにしておく。このプロセスが終わると閉じ、PowerShell 側はそれを見て終了する
    encoded = base64.b64encode(script.encode("utf-16-le")).decode()
    ps = subprocess.Popen(["powershell.exe", "-NoProfile", "-NonInteractive", "-EncodedCommand", encoded],
                          stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    log("WSLg のウィンドウの監視を開始しました")
    try:
        for line in ps.stdout:
            fields = line.split()
            if len(fields) == 2 and fields[0] == "x":
                syncer.forget(int(fields[1]))
            elif len(fields) in (8, 9) and fields[0] == "w":
                hwnd, vx, vy, left, top, width, height = map(int, fields[1:8])
                title = base64.b64decode(fields[8]).decode("utf-8", "replace") if len(fields) == 9 else ""
                # X11 の座標は、Windows の仮想画面の左上を原点にしたもの
                syncer.sync(hwnd, title, (left - vx, top - vy, width, height))
    finally:
        ps.terminate()


if __name__ == "__main__":
    main()
