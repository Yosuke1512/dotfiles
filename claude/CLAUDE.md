@RTK.md

# 応答言語

- ユーザーへの応答は常に日本語で行うこと。

# コミットメッセージ

- コミットメッセージは Conventional Commits（https://www.conventionalcommits.org/ja/v1.0.0/）に従うこと。
- 形式は `<type>(<scope>): <description>`。scope は省略してよい。
- description と本文は日本語で書く。type と scope は英語のままにする。
- type は `feat` / `fix` / `docs` / `style` / `refactor` / `perf` / `test` / `build` / `ci` / `chore` / `revert` から選ぶ。
- 互換性を壊す変更は、type の後に `!` を付けるか、フッターに `BREAKING CHANGE:` を書く。

# Claude Code のスキル

- 自作のスキルは `~/.claude/skills/` ではなく `~/.claude/mods/my-skills/skills/<名前>/SKILL.md` に作ること（`~/.claude/mods` は dotfiles リポジトリの `claude/mods/` へのリンク）。

# カレントディレクトリ

- 処理が終わったら、毎回カレントディレクトリを、Claude Code を開いたときのディレクトリに戻すこと。ユーザーが `!` で実行するコマンドも同じ場所で動くため、移動したままだと相対パスが通らなくなる。
- ほかのフォルダで実行するコマンドは、`(cd docs && make)` のようにかっこで囲み、移動を残さない。
