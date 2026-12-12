#!/bin/bash
# WSL 側の .ahk ファイルの変更を監視し、Windows のスタートアップフォルダに同期する

# リポジトリの ahk/ を監視する（このスクリプトの実体は <ルート>/bin/ にある。シンボリックリンク経由で起動しても実体を指す）
DOTFILES="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
SOURCE_DIR="$DOTFILES/ahk"

# Windows のスタートアップフォルダ（ユーザー名を直接書かず、Windows から取得する）
APPDATA_WIN="$(cmd.exe /c 'echo %APPDATA%' 2>/dev/null | tr -d '\r')"
if [[ -z "$APPDATA_WIN" ]]; then
    echo "エラー: Windows の APPDATA を取得できませんでした（WSL 以外では使えません）" >&2
    exit 1
fi
DEST_DIR="$(wslpath "$APPDATA_WIN")/Microsoft/Windows/Start Menu/Programs/Startup"
if [[ ! -d "$DEST_DIR" ]]; then
    echo "エラー: スタートアップフォルダが見つかりません: $DEST_DIR" >&2
    exit 1
fi

# 起動時に一括同期（停止中の変更や clone 直後の状態を反映する）
# Windows 側にしかない .ahk は消さない
shopt -s nullglob
for f in "$SOURCE_DIR"/*.ahk; do
    cp "$f" "$DEST_DIR/"
done
shopt -u nullglob
echo "起動時の同期完了: $SOURCE_DIR -> $DEST_DIR"

echo "AutoHotKeyファイルの監視を開始しました: $SOURCE_DIR"

# 監視開始（イベント名とファイルパスを "|" 区切りで出力）
inotifywait -m -e close_write,create,delete,move "$SOURCE_DIR" --format '%e|%w%f' |
while IFS='|' read -r events file; do
    # .ahkファイルのみ対象
    [[ "$file" == *.ahk ]] || continue

    name="$(basename "$file")"
    timestamp="$(date '+%Y-%m-%d %H:%M:%S')"

    case "$events" in
        *DELETE*|*MOVED_FROM*)
            # rm で削除された / 別名・別ディレクトリへ移動された → Windows側からも削除
            echo "$timestamp - 削除を検知: $file"
            if [[ -e "$DEST_DIR/$name" ]]; then
                rm -f "$DEST_DIR/$name" && echo "削除完了: $name"
            fi
            ;;
        *CLOSE_WRITE*|*CREATE*|*MOVED_TO*)
            # 作成・保存・移動されてきた → Windows側へコピー
            echo "$timestamp - 変更を検知: $file"
            if [[ -f "$file" ]]; then
                cp "$file" "$DEST_DIR/" && echo "同期完了: $name"
            fi
            ;;
    esac
done
