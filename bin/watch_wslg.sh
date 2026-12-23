#!/bin/bash
# GlazeWM などが WSLg（Linux の GUI アプリ）のウィンドウを動かしたとき、Linux 側（X11）の窓を同じ位置に合わせる
# WSLg のウィンドウを Windows 側で動かしても Linux 側の Weston には伝わらず、マウスの位置がずれるため
# 本体は watch_wslg.py（X11 の窓を動かす）と watch_wslg.ps1（Windows 側で窓の位置を調べる）

# このスクリプトの実体があるフォルダ（シンボリックリンク経由で起動しても実体を指す）
BIN_DIR="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"

if [[ -z "$WSL_DISTRO_NAME" || -z "$DISPLAY" ]]; then
    echo "エラー: WSLg（WSL で DISPLAY がある環境）でしか使えません" >&2
    exit 1
fi

# 止められたら本体も止める
child=""
trap '[[ -n "$child" ]] && kill "$child" 2> /dev/null; exit' TERM INT HUP

# 本体が終了したら（WSLg が再起動して X11 との接続が切れたときなど）、少し待ってやり直す
# pyenv や仮想環境ではなく Ubuntu の Python を使う（標準ライブラリしか使わない）
while true; do
    /usr/bin/python3 -I "$BIN_DIR/watch_wslg.py" &
    child=$!
    wait "$child"
    status=$?
    echo "$(date '+%Y-%m-%d %H:%M:%S') - 本体が終了しました（終了コード $status）。10 秒後にやり直します" >&2
    sleep 10
done
