# dotfiles に追加する候補

## 🔴 追加したほうがよいもの

- [ ] `~/.gitconfig`
  - `git backup` エイリアスなどがある
  - メールアドレスが書かれている。リポジトリを公開するなら `[user]` を `~/.gitconfig.local` に分けて `[include]` で読み込む
- [x] Claude Code の設定：`~/.claude/settings.json`、`~/.claude/CLAUDE.md`、`~/.claude/RTK.md`
  - rtk のフック、プラグイン、応答言語の設定
  - ディレクトリごとではなく、この3つのファイルだけをリンクする
  - `.credentials.json`、`history.jsonl`、`projects/` は管理しない
  - リポジトリでは `claude/` に置く。`.claude/` に置くと、`~/dotfiles` で Claude Code を使ったときにプロジェクトの設定としても読み込まれ、`CLAUDE.md` が2回読み込まれるため
- [ ] rtk の設定：`~/.config/rtk/`（`config.toml`、`filters.toml`、`pipeline.toml`）
  - Claude Code の設定にある `rtk hook claude` が使う
  - `pipeline.toml` に書かれているのは環境変数名だけで、API キーそのものは含まれていない
- [ ] GlazeWM の設定：`C:\Users\yosuk\.glzr\glazewm\config.yaml`
  - 331行あり、今もよく編集している
  - Windows のアプリなので、WezTerm と同じようにリンクではなくコピーで同期する
- [ ] `Obsidian.ahk`
  - Windows のスタートアップフォルダにはあるが、リポジトリの `.ahk/` にはない
  - `watch_ahk.sh` は Windows 側にしかないファイルを消さないため、抜けていても気づかない
  - 中に `C:\Users\yosuk\...` という絶対パスがある
- [ ] JupyterLab の設定：`~/.jupyter/lab/user-settings/`（10ファイル）
  - `jj`→`Esc` などの Vim 用キー設定やフォントサイズを変えている

## 🟡 必要なら追加するもの

- [ ] `~/.pyenv/version`（`3.12.0`）
  - README などにバージョンを書いておくだけでも足りる
- [ ] `~/.config/btop/btop.conf`、`~/.config/htop/htoprc`
  - 自分で設定を変えている場合だけ
  - `htoprc` は htop が自分で書き換えるので、差分が出やすい
  - `btop.log` は管理しない
- [ ] Windows Terminal の `settings.json`
  - 最後の更新が2025年11月で、普段は WezTerm を使っているので優先度は低い
- [ ] `/etc/wsl.conf`
  - `systemd=true` と既定のユーザーを設定している
  - ホームの外にあるので、メモとしてコピーを置いておく程度

## ⚪ 管理しなくてよいもの

- `~/.profile`、`~/.bash_logout`
  - Ubuntu の初期状態とほぼ同じ
  - `.profile` で追加されているのは `. "$HOME/.cargo/env"` の1行だけなので、これは `.bashrc` に移す
- `~/.fzf.bash`
  - fzf のインストーラーが作るファイルで、絶対パスが入っている
  - 新しいマシンでは fzf をインストールし直せば作られる
- `~/.config/lazygit/config.yml`：中身が空
- `~/.ssh/`：`config` はなく、鍵は管理しない
- `~/.claude/` の中のリンク済みの3ファイル以外：下の「`~/.claude/` の内訳」を参照

## `~/.claude/` の内訳

管理するのは `settings.json`、`CLAUDE.md`、`RTK.md` の3つだけ（リンク済み）。

### 管理しないもの：認証情報と個人の記録

- `.credentials.json`：ログイン情報
- `history.jsonl`：入力した内容の履歴
- `projects/`（88MB）：会話の記録とメモリ
- `file-history/`：Claude Code が編集する前のファイルの控え
- `sessions/`、`session-env/`、`shell-snapshots/`、`backups/`、`stats-cache.json`、`telemetry/`、`debug/`

### 管理しないもの：Claude Code が自動で作るもの・ダウンロードしたもの

- `local/`（455MB）：Claude Code 本体
- `remote/`（818MB）、`downloads/`、`cache/`
- `plugins/`（140MB）：マーケットプレースから取ってきたプラグインの中身
  - どのプラグインを使うかは、管理済みの `settings.json`（`enabledPlugins` と `extraKnownMarketplaces`）に書いてある
  - 新しいマシンではそこから入れ直せるので、中身は管理しなくてよいはず
- `skills/synced/`：claude.ai から自動で同期されるスキル
- `skills/.trash/`：削除したスキル

### 管理しないもの：不要なので削除してよいもの

- `skills/replica-*`（11個）
  - プラグイン `replica-skill` の中身と完全に同じ
  - そのため、スキル一覧に同じスキルが2つずつ出ている
- `settings.json.bak`：中身は `{"tui": "fullscreen"}` だけの古い控え

### 迷うもの：メモリ（`projects/*/memory/`）

dotfiles では管理しないほうがよい。

- 保存場所は `-home-yosuke-research-tmp` のように、開いたフォルダの絶対パスで決まる。別のマシンでパスが違うと読み込まれない
- 今メモリが入っているのは `research-tmp` だけで、中身は修論の計画についての個人的なメモ
- 残したいなら、研究のリポジトリ側で管理する

### 今後作ったら管理するもの

自分で書く設定なので、作ったら dotfiles に入れる。今はどれもない。

- `~/.claude/commands/`：自作のスラッシュコマンド
- `~/.claude/agents/`：自作のサブエージェント
- `~/.claude/output-styles/`
- `~/.claude/keybindings.json`
- 自作のスキル（`~/.claude/skills/<名前>/`）
  - `skills/` には Claude Code が自動で書き込む `synced/` や `.trash/` もあるので、丸ごとリンクせず、スキルのフォルダを1つずつリンクする
- ステータスラインやフックで使う自作スクリプト

## その他

- [ ] `task.md` をコミットするか `.gitignore` に入れるか決める
- [ ] ホームに残っている古いファイル `~/..vimrc.un~` と `~/.vimrc~` を消す
- [ ] 重複している `~/.claude/skills/replica-*`（11個）と、古い控え `~/.claude/settings.json.bak` を消す
- [ ] リンクした後に、アプリから一度設定を変えて、リンクが外れないか確認する
  - Claude Code、JupyterLab、htop は画面から変えた設定を自分で書き込む
  - 書き込み方によっては、シンボリックリンクが普通のファイルに置き換わる
