#!/usr/bin/env bash
# Symlink each config dir into ~/.config. Existing dirs are moved to *.bak.<timestamp>, never deleted.
set -euo pipefail

src="$(cd "$(dirname "$0")" && pwd)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
mkdir -p "$cfg"

for d in hypr kitty quickshell wallpapers emacs emacs-code; do
    target="$cfg/$d"
    if [ -L "$target" ]; then
        rm "$target"
    elif [ -e "$target" ]; then
        mv "$target" "$target.bak.$(date +%s)"
        echo "backed up $target"
    fi
    ln -s "$src/$d" "$target"
    echo "linked $target -> $src/$d"
done

# App-launcher entry for the coding Emacs (emacs --init-directory ~/.config/emacs-code).
mkdir -p "$HOME/.local/share/applications"
ln -sf "$src/emacs-code/emacs-code.desktop" "$HOME/.local/share/applications/emacs-code.desktop"

# Emacs loads these instead of ~/.config/emacs when they exist, so move them aside.
for old in "$HOME/.emacs" "$HOME/.emacs.el" "$HOME/.emacs.d"; do
    if [ -e "$old" ] || [ -L "$old" ]; then
        mv "$old" "$old.bak.$(date +%s)"
        echo "backed up $old (Emacs would load it instead of $cfg/emacs)"
    fi
done
