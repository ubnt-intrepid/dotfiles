# My latest dotfiles

[chezmoi](https://www.chezmoi.io/) で管理する。

## Installation

```sh
# macOS: Homebrew と chezmoi を入れる
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
brew install chezmoi

# ~/.local/share/chezmoi に clone し、差分を確認してから反映する
chezmoi init ubnt-intrepid
chezmoi diff
chezmoi apply

# formula/cask を入れる (手動)
brew bundle --file="$(chezmoi source-path)/Brewfile"
```

## 運用

* 編集: `chezmoi edit <target>` または `chezmoi cd` でソースを直接編集し、`chezmoi apply` で反映する
* ホーム側で変更されたファイル (karabiner.json, nvim/lazy-lock.json など) は `chezmoi re-add` でソースへ戻す
* マシン固有の設定は chezmoi では管理せず、ホーム側に直接置く
  * `~/.config/ghostty/config.local` (例: `dot_config/ghostty/config.local.example`)
  * `~/.config/mise/config.local.toml`
  * `~/.gitconfig` (`dot_config/git/README.md` 参照)
