#!/usr/bin/env bash
# Install living-ascii for the current user.
#
#   ./install.sh              install (files are linked to this folder, so `git pull` updates them)
#   ./install.sh --copy       copy the files instead of linking them
#   ./install.sh --konsole    also make Konsole start fish
#   ./install.sh --no-service do not start the photo watcher
#   ./install.sh --no-logos   do not copy the logos/ and photos/ folders of this repo
#   ./install.sh --no-keys    do not set the sidebar's shortcuts (Meta+Shift+W, Meta+Ctrl+W)
#
# Safe to run again. Any existing file it replaces is moved to
# ~/.local/share/fastfetch-ascii-art-terminal-theme/backups/<date>/ (same path as in your home folder).
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE=link; SERVICE=1; KONSOLE=0; LOGOS=1; KEYS=1
for a in "$@"; do
  case "$a" in
    --copy) MODE=copy ;;
    --no-service) SERVICE=0 ;;
    --konsole) KONSOLE=1 ;;
    --no-logos) LOGOS=0 ;;
    --no-keys) KEYS=0 ;;
    -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $a (see --help)"; exit 2 ;;
  esac
done
STAMP=$(date +%Y%m%d-%H%M%S)
BACKUP="$HOME/.local/share/fastfetch-ascii-art-terminal-theme/backups/$STAMP"
backup() {  # move (or copy, with "keep") a file into the backup folder, same relative path
  local f="$1" rel="${1#"$HOME"/}"
  mkdir -p "$BACKUP/$(dirname "$rel")"
  if [ "${2:-}" = keep ]; then cp -P "$f" "$BACKUP/$rel"; else mv "$f" "$BACKUP/$rel"; fi
  say "backup   $BACKUP/$rel"
}
say()  { printf '%s\n' "$*"; }
step() { printf '\n== %s\n' "$*"; }

# how to install a package here: pkg ARCH-NAME [DEBIAN-NAME] [FEDORA-NAME]
pkg() {
  if   command -v pacman >/dev/null; then echo "sudo pacman -S $1"
  elif command -v apt    >/dev/null; then echo "sudo apt install ${2:-$1}"
  elif command -v dnf    >/dev/null; then echo "sudo dnf install ${3:-${2:-$1}}"
  elif command -v zypper >/dev/null; then echo "sudo zypper install ${3:-${2:-$1}}"
  else echo "your package manager: $1"; fi
}

# --- 1. dependencies ------------------------------------------------------------
step "Checking dependencies"
missing=()
for c in fish fastfetch python3 ffmpeg ffprobe; do
  command -v "$c" >/dev/null 2>&1 || missing+=("$c")
done
if [ ${#missing[@]} -gt 0 ]; then
  say "Missing: ${missing[*]}"
  if   command -v pacman >/dev/null; then say "Install with: sudo pacman -S --needed fish fastfetch python ffmpeg starship eza"
  elif command -v apt    >/dev/null; then say "Install with: sudo apt install fish fastfetch python3 ffmpeg eza   (starship: https://starship.rs)"
  elif command -v dnf    >/dev/null; then say "Install with: sudo dnf install fish fastfetch python3 ffmpeg eza starship"
  fi
  exit 1
fi
say "Required tools found: fish fastfetch python3 ffmpeg"
for c in starship eza gio rclone; do
  command -v "$c" >/dev/null 2>&1 && say "Optional: $c found" || say "Optional: $c not found ($( case $c in
      starship) echo "prompt colours need it";; eza) echo "ls colours need it";; gio) echo "liv remove needs it to use the Trash";;
      rclone) echo "a phone inbox in the cloud needs it: $(pkg rclone)";; esac))"
done
# the desktop part: wallpapers, the living wallpaper, the sidebar and its terminal
QT_QML=$(qmake6 -query QT_INSTALL_QML 2>/dev/null || echo /usr/lib/qt6/qml)
python3 -c 'import cairo' 2>/dev/null && say "Desktop: pycairo found" \
  || say "Desktop: pycairo not found (the wallpapers need it: $(pkg python-cairo python3-cairo))"
{ command -v qml6 >/dev/null || [ -x /usr/lib/qt6/bin/qml ]; } && say "Desktop: qml6 found" \
  || say "Desktop: qml6 not found (the sidebar needs it: $(pkg qt6-declarative qml6-module-qtquick qt6-qtdeclarative))"
[ -d "$QT_QML/org/kde/layershell" ] && say "Desktop: KDE layer-shell found" \
  || say "Desktop: KDE layer-shell not found (the sidebar needs it: $(pkg layer-shell-qt liblayershellqtinterface6 layer-shell-qt))"
[ -d "$QT_QML/QMLTermWidget" ] && say "Desktop: qmltermwidget found" \
  || say "Desktop: qmltermwidget not found (the sidebar's terminal needs it: $(pkg qmltermwidget))"

# --- 2. files -------------------------------------------------------------------
place() {  # place SOURCE TARGET [copy]
  local src="$1" dst="$2" how="${3:-$MODE}"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    say "ok       $dst"; return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    if [ "$how" = copy ] && [ -f "$dst" ] && cmp -s "$src" "$dst"; then say "ok       $dst"; return; fi
    backup "$dst"
  fi
  if [ "$how" = copy ]; then cp "$src" "$dst"; else ln -s "$src" "$dst"; fi
  say "$( [ "$how" = copy ] && echo copied || echo linked )   $dst"
}

step "Installing files ($MODE)"
# liv is the one command on the PATH; the programs it runs stay in ~/.local/lib/living-ascii
LIB="$HOME/.local/lib/living-ascii"
for f in "$REPO"/bin/*; do
  [ -f "$f" ] || continue
  chmod +x "$f"; place "$f" "$LIB/$(basename "$f")"
  # the names from before liv (wall, logo-drop...): their links on the PATH go
  old="$HOME/.local/bin/$(basename "$f")"
  if [ "$(basename "$f")" != liv ] && [ -L "$old" ] && [ "$(readlink "$old")" = "$f" ]; then rm "$old"; say "removed  $old (now: liv)"; fi
done
place "$REPO/bin/liv" "$HOME/.local/bin/liv"
# fish functions and completions of before liv (links into this folder, gone from it)
for l in "$HOME"/.config/fish/functions/*.fish "$HOME"/.config/fish/completions/*.fish; do
  if [ -L "$l" ] && [ ! -e "$l" ] && [[ "$(readlink "$l")" == "$REPO"/* ]]; then rm "$l"; say "removed  $l (now: liv)"; fi
done
for f in "$REPO"/fish/functions/*.fish; do place "$f" "$HOME/.config/fish/functions/$(basename "$f")"; done
for f in "$REPO"/fish/completions/*.fish; do place "$f" "$HOME/.config/fish/completions/$(basename "$f")"; done
place "$REPO/fish/photo-logo-theme.fish" "$HOME/.config/fish/photo-logo-theme.fish"
place "$REPO/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
# the living wallpaper plugin (wall live on), a folder
LIVE="$HOME/.local/share/plasma/wallpapers/fastfetch.livingascii"
if [ "$MODE" = copy ]; then
  { [ -e "$LIVE" ] || [ -L "$LIVE" ]; } && { [ -L "$LIVE" ] && rm "$LIVE" || backup "$LIVE"; }
  mkdir -p "$(dirname "$LIVE")"; cp -r "$REPO/plasma/living-ascii" "$LIVE"; say "copied   $LIVE"
else
  place "$REPO/plasma/living-ascii" "$LIVE"
fi
# the sidebar (wall panel): next to the scripts when linked, copied otherwise
if [ "$MODE" = copy ]; then
  rm -rf "$HOME/.local/share/fastfetch-ascii-art-terminal-theme/panel"
  mkdir -p "$HOME/.local/share/fastfetch-ascii-art-terminal-theme"
  cp -r "$REPO/panel" "$HOME/.local/share/fastfetch-ascii-art-terminal-theme/panel"; say "copied   sidebar"
fi
# the folders that differ from one computer to another (liv settings; ~/Images in French)
PHOTOS_IN=$(python3 "$REPO/bin/settings" get photos_in)
WALLS=$(python3 "$REPO/bin/settings" get wallpapers_dir)
mkdir -p "$HOME/.config/fastfetch/logos" "$PHOTOS_IN/done" "$HOME/.cache"

# load fastfetch-ascii-art-terminal-theme from config.fish (once)
CONFIG="$HOME/.config/fish/config.fish"
mkdir -p "$(dirname "$CONFIG")"; touch "$CONFIG"
if grep -q 'photo-logo-theme.fish' "$CONFIG"; then
  say "ok       $CONFIG already loads fastfetch-ascii-art-terminal-theme"
else
  backup "$CONFIG" keep
  printf '\n# fastfetch-ascii-art-terminal-theme\nsource ~/.config/fish/photo-logo-theme.fish\n' >> "$CONFIG"
  say "added    'source ~/.config/fish/photo-logo-theme.fish' to $CONFIG"
fi
# the converter scripts live in ~/.local/bin: make sure fish can find them
if ! grep -q 'local/bin' "$CONFIG" && ! fish -c 'contains ~/.local/bin $PATH' 2>/dev/null; then
  printf 'fish_add_path -g ~/.local/bin\n' >> "$CONFIG"
  say "added    ~/.local/bin to fish's PATH"
fi

# --- 3. logos and photos shipped with the repo ----------------------------------
if [ "$LOGOS" = 1 ]; then
  n=0
  if [ -d "$REPO/logos" ]; then
    for f in "$REPO"/logos/*.txt; do
      [ -e "$f" ] || continue
      t="$HOME/.config/fastfetch/logos/$(basename "$f")"
      [ -e "$t" ] || { cp "$f" "$t"; n=$((n+1)); }
    done
  fi
  m=0
  if [ -d "$REPO/photos" ]; then
    for f in "$REPO"/photos/*; do
      [ -f "$f" ] || continue
      t="$PHOTOS_IN/done/$(basename "$f")"
      [ -e "$t" ] || { cp "$f" "$t"; m=$((m+1)); }
    done
  fi
  step "Logos"
  say "$n logos and $m photos copied (existing ones were left alone)"
fi

# --- 4. photo watcher -----------------------------------------------------------
step "Photo watcher"
if [ "$SERVICE" = 1 ] && systemctl --user show-environment >/dev/null 2>&1; then
  for f in "$REPO"/systemd/*; do place "$f" "$HOME/.config/systemd/user/$(basename "$f")" copy; done
  systemctl --user daemon-reload
  python3 "$REPO/bin/settings" apply                    # the watcher looks in photos_in
  systemctl --user enable --now logo-convert.path >/dev/null 2>&1
  systemctl --user is-active --quiet logo-convert.path && say "watching $PHOTOS_IN" || say "WARNING: watcher did not start (systemctl --user status logo-convert.path)"
  INBOX=$(python3 "$REPO/bin/logo-inbox" where 2>/dev/null || true)
  if [ -n "$INBOX" ]; then
    systemctl --user enable --now logo-inbox.timer >/dev/null 2>&1
    say "phone inbox: looking in $INBOX every 10 min (liv inbox status)"
  else
    say "phone inbox: not set up. To send pictures from your phone: liv inbox setup (see docs/phone-inbox.md)"
  fi
  systemctl --user enable --now wall.timer >/dev/null 2>&1
  systemctl --user is-active --quiet wall.timer && say "desktop slideshow ready (start it with: liv slideshow on, then liv live on)" || say "WARNING: wall.timer did not start"
  if python3 -c 'import cairo' 2>/dev/null; then
    systemctl --user enable --now logo-wallpapers.path >/dev/null 2>&1
    systemctl --user start --no-block logo-wallpapers.service >/dev/null 2>&1 || true   # in the background
    systemctl --user is-active --quiet logo-wallpapers.path && say "wallpapers kept in $WALLS" || say "WARNING: wallpaper watcher did not start"
    # (counted so that a folder not made yet counts 0, without stopping the installer)
    n=$( { find "$WALLS" -maxdepth 1 -name '*.png' 2>/dev/null || true; } | wc -l)
    live=$( { find "$HOME/.local/share/fastfetch-ascii-art-terminal-theme/live" -maxdepth 1 -name '*.json' 2>/dev/null || true; } | wc -l)
    if [ "$n" -gt "$live" ]; then
      say "living wallpaper: preparing $((n - live)) pictures in the background (about $(( (n - live) / 150 + 1 )) min);"
      say "                  until then they show as still pictures (progress: journalctl --user -u logo-wallpapers -f)"
    fi
  else
    say "wallpapers skipped: needs pycairo ($(pkg python-cairo python3-cairo)), then run ./install.sh again"
  fi
else
  say "skipped (convert photos by hand with: ~/.local/lib/living-ascii/logo-convert photo.jpg)"
fi

# --- 5. Konsole -----------------------------------------------------------------
if [ "$KONSOLE" = 1 ]; then
  step "Konsole"
  FISH=$(command -v fish)
  PROFILE=$(sed -n 's/^DefaultProfile=//p' "$HOME/.config/konsolerc" 2>/dev/null | head -1)
  if [ -z "$PROFILE" ]; then
    PROFILE="photo-logo-theme.profile"
    mkdir -p "$HOME/.local/share/konsole"
    [ -f "$HOME/.local/share/konsole/$PROFILE" ] || printf '[General]\nName=photo-logo-theme\nParent=FALLBACK/\n' > "$HOME/.local/share/konsole/$PROFILE"
    KW=$(command -v kwriteconfig6 || command -v kwriteconfig5 || true)
    if [ -n "$KW" ]; then "$KW" --file konsolerc --group "Desktop Entry" --key DefaultProfile "$PROFILE"
    else printf '[Desktop Entry]\nDefaultProfile=%s\n' "$PROFILE" >> "$HOME/.config/konsolerc"; fi
  fi
  P="$HOME/.local/share/konsole/$PROFILE"
  [ -f "$P" ] && backup "$P" keep
  KW=$(command -v kwriteconfig6 || command -v kwriteconfig5 || true)
  if [ -n "$KW" ]; then
    "$KW" --file "$P" --group General --key Command "$FISH"
  else
    python3 -I - "$P" "$FISH" <<'EOF'
import configparser, sys
c = configparser.ConfigParser(interpolation=None); c.optionxform = str
c.read(sys.argv[1])
if not c.has_section("General"): c.add_section("General")
c["General"]["Command"] = sys.argv[2]
with open(sys.argv[1], "w") as f: c.write(f, space_around_delimiters=False)
EOF
  fi
  say "Konsole profile '$PROFILE' now starts $FISH (restart Konsole)"
fi

# --- 6. the sidebar's shortcuts --------------------------------------------------
if [ "$KEYS" = 1 ] && command -v busctl >/dev/null && busctl --user status org.kde.kglobalaccel >/dev/null 2>&1; then
  step "Sidebar shortcuts"
  for k in "key Meta+Shift+W" "go-key Meta+Ctrl+W"; do
    set -- $k
    out=$(python3 "$REPO/bin/wall" panel "$1" "$2" 2>&1) && say "set      ${out#*: }" \
      || say "skipped  $2: ${out#*: } (choose another: liv sidebar $1 COMBO)"
  done
fi

step "Done"
say "Open a new fish terminal to see a logo."
say "Add photos by dropping .jpg files into $PHOTOS_IN"
say "Your folders, terminal, font, phone inbox: liv settings"
say "Start the desktop: liv slideshow on, then liv live on.  Meta+Shift+W: the sidebar."
say "Every command: liv help"
