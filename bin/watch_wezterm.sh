#!/bin/bash
# WSL 側の WezTerm の設定（*.lua）の変更を監視し、Windows のユーザーフォルダに同期する
# Windows のアプリは WSL のシンボリックリンクを辿れないので、コピーで同期する

# リポジトリの wezterm/ を監視する（このスクリプトの実体は <ルート>/bin/ にある。シンボリックリンク経由で起動しても実体を指す）
DOTFILES="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
SOURCE_DIR="$DOTFILES/wezterm"

# Windows のユーザーフォルダ（ユーザー名を直接書かず、Windows から取得する）
USERPROFILE_WIN="$(cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')"
if [[ -z "$USERPROFILE_WIN" ]]; then
    echo "エラー: Windows の USERPROFILE を取得できませんでした（WSL 以外では使えません）" >&2
    exit 1
fi
DEST_DIR="$(wslpath "$USERPROFILE_WIN")/.config/wezterm"
mkdir -p "$DEST_DIR"

# 内容が違うときだけコピーする（同じ内容で上書きして WezTerm に再読み込みさせない）
sync_file() {
    local file="$1"
    local name
    name="$(basename "$file")"
    if ! cmp -s "$file" "$DEST_DIR/$name"; then
        cp "$file" "$DEST_DIR/" && echo "同期完了: $name"
    fi
}

# 起動時に一括同期（停止中の変更や clone 直後の状態を反映する）
shopt -s nullglob
for f in "$SOURCE_DIR"/*.lua; do
    sync_file "$f"
done
shopt -u nullglob
echo "起動時の同期完了: $SOURCE_DIR -> $DEST_DIR"

echo "WezTerm の設定の監視を開始しました: $SOURCE_DIR"

# 監視開始（イベント名とファイルパスを "|" 区切りで出力）
# 削除は Windows 側に反映しない。エディタによっては保存時に元のファイルを別名に移してから
# 書き直すので、削除まで反映すると保存のたびに WezTerm の設定が一瞬消えてしまう
inotifywait -m -e close_write,moved_to "$SOURCE_DIR" --format '%e|%w%f' |
while IFS='|' read -r events file; do
    # .lua ファイルのみ対象
    [[ "$file" == *.lua ]] || continue
    [[ -f "$file" ]] || continue

    echo "$(date '+%Y-%m-%d %H:%M:%S') - 変更を検知 ($events): $file"
    sync_file "$file"
done
