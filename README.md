# Celeste rice

A Hyprland + Quickshell setup themed after Celeste from Deadlock: a night-navy base, cobalt and electric-blue light streaks, and magenta/violet accents.

![wallpaper](wallpapers/celeste.jpg)

## Palette

| role | hex |
|---|---|
| base | `#0d0b1a` |
| surface | `#1a1530` |
| overlay | `#2a2350` |
| text | `#e6e1ff` |
| muted | `#8a84b0` |
| cobalt | `#4a6cf7` |
| electric | `#7fb2ff` |
| violet | `#9a6bff` |
| magenta | `#e05fd0` |
| coral | `#ec7a5c` |
| red | `#ff5c8a` |

In QML, every color comes from `quickshell/Theme.qml`.

## What's in it

- **hypr/**: Hyprland config (`hyprland.lua`, the Lua format Hyprland uses since 0.55). Tiling by default; floating windows get a magenta border, open centered, and can be moved and resized from the keyboard. Volume control, network/bluetooth settings, the calculator, file pickers and Picture-in-Picture (pinned) float on their own. Also includes a cobalt→violet→magenta border gradient, blur, violet-tinted shadows and snappy animations, plus hyprpaper
- **kitty/**: a 16-color terminal scheme built from the palette
- **quickshell/**
  - `Bar.qml`: workspace pills, clock, system tray, volume (scroll to change it, click to mute), battery (only on laptops) and a power button
  - `Launcher.qml`: an app launcher you can search
  - `Notifications.qml`: the notification daemon. Popups show in the top-right and close after 5s. Critical ones stay until you click them.
  - `PowerMenu.qml`: lock / logout / reboot / shutdown
  - `ControlCenter.qml`: opens from the 󰒓 bar button. Wi-Fi (with a network list and password prompt), Bluetooth devices, power profile, night light, Do Not Disturb, and volume / mic / brightness sliders
  - `SettingsWindow.qml`: opens from the gear in the control center. Change gaps, rounding, border size and blur live, and pick a wallpaper from `~/.config/wallpapers`. Your choices are saved in `~/.local/state/celeste/`, outside the repo.
  - `Cheatsheet.qml`: on-screen keybind list (`SUPER + /`). If you change binds in `hyprland.lua`, update its list too.
- **emacs/**: Emacs for notes and creative writing, with Vim keys (evil) and a `SPC` leader menu (which-key shows the options as you type). `themes/celeste-theme.el` is a theme built from the palette, plus doom-modeline, nerd icons and a dashboard start screen. Fuzzy menus and search come from Vertico, Orderless, Marginalia and Consult, and Corfu adds completion popups. Linked notes (Denote) live in `~/notes`, with backlinks, tags and full-text search. Spell checking covers English and Brazilian Portuguese at the same time (jinx), and grammar runs offline through LanguageTool (ltex-ls-plus). Writing tools: a centered column, focus mode, word count and word goals, synonyms (Power Thesaurus) and a dictionary (dict.org), nicer Org (org-modern) and Markdown. Accents come from the ABNT layout's dead keys; `SPC w a` turns on Emacs's own accent input (`~a` → ã, `'e` → é, `,c` → ç) for when they don't work.
- **emacs-code/**: a second Emacs, for coding, that mirrors `nvim/init.lua`: evil, the same `SPC` leader keys (`SPC f` find, `SPC l` LSP, `SPC g` git), LSP through Eglot (clangd, rust-analyzer, typescript-language-server, lua-language-server) and tree-sitter modes that install their grammars on first use. On top of that: Magit, compile mode with clickable errors (`SPC c`, plus `SPC c d` to write `compile_commands.json`), a debugger (dape), a toggleable terminal (eat, `M-t`) and editable grep results (Embark + wgrep). It shares the Celeste theme with `emacs/` and keeps its own packages and history. Start it from the launcher ("Emacs (code)") or with `emacs --init-directory ~/.config/emacs-code`.

## Dependencies

`hyprland`, `hyprpaper`, `quickshell`, `kitty`, `pipewire` + `wireplumber`, `upower`, `ttf-jetbrains-mono-nerd`, and `hyprlock` for the Lock button. The control center also uses `networkmanager` (Wi-Fi), `bluez` + `bluez-utils` (Bluetooth), `power-profiles-daemon`, `brightnessctl` and `hyprsunset` (night light).

Arch: `sudo pacman -S hyprland hyprpaper kitty pipewire wireplumber upower ttf-jetbrains-mono-nerd hyprlock networkmanager bluez bluez-utils power-profiles-daemon brightnessctl hyprsunset`, then get `quickshell` from the AUR (`yay -S quickshell`).

Emacs: `sudo pacman -S emacs-wayland enchant hunspell hunspell-en_us jre-openjdk ripgrep ttf-nerd-fonts-symbols-mono base-devel`, then `yay -S hunspell-pt-br ltex-ls-plus`. The first start downloads the packages from MELPA (about a minute) and compiles jinx's small C module. Grammar checking is skipped if `ltex-ls-plus` isn't installed. Synonyms and the dictionary need internet.

Coding Emacs: `sudo pacman -S clang rust-analyzer typescript-language-server lua-language-server fd ripgrep gdb lldb cmake bear`. Tree-sitter grammars build with the C compiler from `base-devel`; Emacs asks once per language.

Don't run another notification daemon (mako, dunst, swaync) alongside this one. Quickshell needs to own the notification service.

## Install

```sh
git clone https://github.com/ArielNya/dotfile ~/dotfile
cd ~/dotfile && ./install.sh
hyprctl reload   # or log out and back in
```

## Keybinds

| keys | action |
|---|---|
| `SUPER + Return` | kitty |
| `SUPER + Space` | launcher |
| `SUPER + Escape` | power menu |
| `SUPER + /` | keybind cheatsheet (Esc closes it) |
| `SUPER + A` | control center |
| `SUPER + ,` | settings |
| `SUPER + Q` | close window |
| `SUPER + V` | float (and center) / tile |
| `SUPER + F` | fullscreen |
| `SUPER + C` | center floating window |
| `SUPER + SHIFT + P` | pin window to every workspace |
| `SUPER + ALT + arrows` | move floating window |
| `SUPER + CTRL + arrows` | resize window |
| `SUPER + S` / `SUPER + SHIFT + S` | show scratchpad / send window to it |
| `SUPER + 1-9` | go to workspace |
| `SUPER + SHIFT + 1-9` | move window to workspace |
| `SUPER + drag` | move (left) / resize (right) |
| 3-finger swipe | next / previous workspace |

### Emacs

`SPC h h` shows the full keybind help inside Emacs. Press `SPC` and wait to see every leader menu. In insert mode the leader is `M-SPC`.

| keys | action |
|---|---|
| `SPC SPC` | switch buffer |
| `SPC f f` / `SPC f r` | find file / recent files |
| `SPC n n` | new linked note (asks for title and tags) |
| `SPC n f` | find a note (or create it) |
| `SPC n l` / `SPC n b` | link to a note / show backlinks |
| `SPC n i` | quick note into `~/notes/inbox.org` |
| `SPC n a` | agenda |
| `SPC n S` | new story folder (asks title and language) |
| `SPC p o` / `SPC p c` | story overview / new chapter |
| `SPC p f` / `SPC p b` / `SPC p p` | file in this story / its bible / switch story |
| `SPC s p` / `SPC s w` / `SPC s b` | search this story / the word under the cursor / its bible |
| `SPC w e` | copy this chapter as HTML for AO3 |
| `SPC s n` | search the text of all notes |
| `SPC w w` / `SPC w f` | centered column / focus mode |
| `SPC w g` | set a word goal (shown in the modeline) |
| `SPC w t` / `SPC w d` | synonyms / dictionary for the word at point |
| `SPC w l` | grammar language: pt-BR ⇄ en-US |
| `SPC w a` | accent input (fallback for dead keys) |
| `z=` | fix spelling |
| `]s` / `[s` | next / previous misspelling |
| `]g` / `[g` | next / previous grammar issue |
| `SPC h h` | keybind help |

Stories live in `~/notes/stories/<name>/`: `story.org` (summary, AO3 info, chapter plan), `bible/` (characters, places, timeline, lore) and `chapters/01-….org`. Each story remembers its grammar language in its own `.dir-locals.el`, so an English story is checked in English and everything else stays in Portuguese.

Grammar is checked in Portuguese by default. To check one file in English, put `# LTeX: language=en-US` at its top (Org) or `<!-- LTeX: language=en-US -->` (Markdown).

### Emacs (code)

Same leader idea, with the nvim keys. `SPC h h` lists everything.

| keys | action |
|---|---|
| `SPC f f` / `SPC f g` / `SPC f w` | find file / grep / grep the word under the cursor |
| `SPC f b` / `SPC f o` / `SPC f r` | buffers / recent files / resume last search |
| `gd` / `K` | go to definition / docs |
| `SPC l f` / `SPC l r` / `SPC l a` | format / rename / code action |
| `SPC l R` / `SPC l s` / `SPC l S` | references / symbols in file / in project |
| `]d` / `[d` | next / previous diagnostic |
| `SPC g g` | Magit (`s` stage, `c c` commit, `P p` push, `?` all keys) |
| `]h` / `[h` | next / previous git hunk |
| `SPC c c` / `SPC c r` | compile / compile again (`RET` on an error jumps to it) |
| `SPC c d` | write `compile_commands.json` (CMake or bear) and reconnect clangd |
| `SPC d d` / `SPC d b` | start debugger / toggle breakpoint |
| `M-t` / `SPC t` | toggle the bottom terminal |
| `C-.` then `E` in a grep | export hits, `i` to edit them, `C-c C-c` to write the files |
| `SPC e` / `SPC E` | file browser here / at project root |

## If something looks off

- **No wallpaper**: `hyprpaper.conf` uses the block syntax from hyprpaper 0.8. On an older hyprpaper, switch to the commented `preload`/`wallpaper` lines in that file.
- **Config errors after `hyprctl reload`**: this config needs Hyprland 0.55 or newer (`hyprctl version`). Run `hyprctl configerrors` to see what failed.
- **`cannot open ~/.config/hypr/hyprland.lua`**: your `~/.config/hypr` has no `hyprland.lua`. Pull the latest version of this repo and run `install.sh` again.
- **QML errors**: run `qs` in a terminal to see them.
- **Emacs looks unchanged**: `~/.emacs` or `~/.emacs.d` takes priority over `~/.config/emacs`. `install.sh` moves them to `*.bak.*`; run it again. Inside Emacs, `M-: user-init-file` shows which config it loaded, and `emacs --debug-init` shows startup errors.
