#!/usr/bin/env bash
# Remove living-ascii. Your logos (~/.config/fastfetch/logos), photos
# (~/Pictures/logos-in, or the folder liv settings names) and the backups made by
# install.sh (~/.local/share/fastfetch-ascii-art-terminal-theme/backups) are kept, and
# so are the wallpapers (~/Pictures/logo-wallpapers).
#
#   ./uninstall.sh           remove the programs, the plugin, the sidebar, the services,
#                            and what extending pictures needs (its Python environment and models)
#   ./uninstall.sh --purge   also your settings, state and caches (saved configurations,
#                            sidebar settings, slideshow state...); never your images
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PURGE=0
for a in "$@"; do
  case "$a" in
    --purge) PURGE=1 ;;
    -h|--help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $a (see --help)"; exit 2 ;;
  esac
done
say() { printf '%s\n' "$*"; }

remove() {  # remove TARGET if it is our link, or an unchanged copy of SOURCE
  local src="$1" dst="$2"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then rm "$dst"; say "removed  $dst"
  elif [ -f "$dst" ] && cmp -s "$src" "$dst"; then rm "$dst"; say "removed  $dst"
  elif [ -e "$dst" ]; then say "kept     $dst (changed since install)"; fi
}

if systemctl --user show-environment >/dev/null 2>&1; then
  if command -v liv >/dev/null; then
    liv status 2>/dev/null | grep -q '^liv: stopped' && liv start >/dev/null 2>&1   # liv stop: back first,
    liv slideshow off >/dev/null 2>&1                                             # then your wallpaper
  fi
  systemctl --user disable --now logo-convert.path logo-wallpapers.path wall.timer logo-inbox.timer >/dev/null 2>&1 || true
  for f in "$REPO"/systemd/*; do remove "$f" "$HOME/.config/systemd/user/$(basename "$f")"; done
  rm -f "$HOME/.config/systemd/user/logo-convert.path.d/folder.conf"   # (liv settings: another photos folder)
  rmdir "$HOME/.config/systemd/user/logo-convert.path.d" 2>/dev/null || true
  systemctl --user daemon-reload || true
fi
for f in "$REPO"/bin/*; do
  [ -f "$f" ] || continue
  remove "$f" "$HOME/.local/lib/living-ascii/$(basename "$f")"
  remove "$f" "$HOME/.local/bin/$(basename "$f")"            # liv (and names from before it)
done
# extending pictures: stop it if it works in the background, then its environment and models
LOCK="${XDG_RUNTIME_DIR:-/tmp}/living-ascii-extend.lock"
pid=$(cat "$LOCK" 2>/dev/null || true)
if [[ "$pid" =~ ^[0-9]+$ ]] && grep -q extend-pictures "/proc/$pid/cmdline" 2>/dev/null; then kill "$pid" 2>/dev/null || true; fi
rm -f "$LOCK"
pid=$(cat "${XDG_RUNTIME_DIR:-/tmp}/living-ascii-puddle.lock" 2>/dev/null || true)   # the puddles being made
if [[ "$pid" =~ ^[0-9]+$ ]] && grep -q logo-wallpapers "/proc/$pid/cmdline" 2>/dev/null; then kill "$pid" 2>/dev/null || true; fi
rm -f "${XDG_RUNTIME_DIR:-/tmp}/living-ascii-puddle.lock"
pid=$(cat "${XDG_RUNTIME_DIR:-/tmp}/living-ascii-ext-edges.lock" 2>/dev/null || true)   # the extensions' edge maps
if [[ "$pid" =~ ^[0-9]+$ ]] && grep -q logo-wallpapers "/proc/$pid/cmdline" 2>/dev/null; then kill "$pid" 2>/dev/null || true; fi
rm -f "${XDG_RUNTIME_DIR:-/tmp}/living-ascii-ext-edges.lock"
if [ -d "$HOME/.local/share/living-ascii" ]; then
  rm -rf "$HOME/.local/share/living-ascii"; say "removed  $HOME/.local/share/living-ascii (environment and LaMa)"
fi
for m in u2net isnet-anime; do                              # the cut-out models rembg downloaded for it
  if [ -d "$HOME/.rembg/models/$m" ]; then rm -rf "$HOME/.rembg/models/$m"; say "removed  $HOME/.rembg/models/$m"; fi
done
rmdir "$HOME/.rembg/models" "$HOME/.rembg" 2>/dev/null || true   # only if nothing else is there
rm -rf "$HOME/.local/lib/living-ascii/__pycache__"         # made by python while it ran
rmdir "$HOME/.local/lib/living-ascii" 2>/dev/null || true
for f in "$REPO"/fish/functions/*.fish; do remove "$f" "$HOME/.config/fish/functions/$(basename "$f")"; done
for f in "$REPO"/fish/completions/*.fish; do remove "$f" "$HOME/.config/fish/completions/$(basename "$f")"; done
remove "$REPO/fish/photo-logo-theme.fish" "$HOME/.config/fish/photo-logo-theme.fish"
remove "$REPO/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
LIVE="$HOME/.local/share/plasma/wallpapers/fastfetch.livingascii"
if [ -L "$LIVE" ] && [ "$(readlink "$LIVE")" = "$REPO/plasma/living-ascii" ]; then rm "$LIVE"; say "removed  $LIVE"
elif [ -d "$LIVE" ] && diff -rq "$REPO/plasma/living-ascii" "$LIVE" >/dev/null 2>&1; then rm -r "$LIVE"; say "removed  $LIVE"
elif [ -e "$LIVE" ]; then say "kept     $LIVE (changed since install)"; fi
rm -rf "$HOME/.local/share/fastfetch-ascii-art-terminal-theme/panel"
if command -v busctl >/dev/null && busctl --user status org.kde.kglobalaccel >/dev/null 2>&1; then   # the shortcuts, always
  python3 "$REPO/bin/wall" panel key none >/dev/null 2>&1 || true
  python3 "$REPO/bin/wall" panel go-key none >/dev/null 2>&1 || true
  rm -f "$HOME"/.local/share/applications/{wall-panel,wall-panel-go,living-ascii-sidebar,living-ascii-sidebar-go}.desktop; say "removed  sidebar shortcuts"
fi

CONFIG="$HOME/.config/fish/config.fish"
if [ -f "$CONFIG" ] && grep -q 'fastfetch-ascii-art-terminal-theme' "$CONFIG"; then
  mkdir -p "$HOME/.local/share/fastfetch-ascii-art-terminal-theme/backups"
  cp "$CONFIG" "$HOME/.local/share/fastfetch-ascii-art-terminal-theme/backups/config.fish.before-uninstall"
  sed -i '/^# fastfetch-ascii-art-terminal-theme/d; /photo-logo-theme\.fish/d' "$CONFIG"
  say "removed  fastfetch-ascii-art-terminal-theme lines from $CONFIG"
fi
if [ "$PURGE" = 1 ]; then
  rm -f "$HOME"/.config/{logo-wall-presets.json,wall-panel.conf,logo-convert.conf}
  rm -rf "$HOME/.local/state/logo-wall" "$HOME/.cache/fastfetch-ascii-art-terminal-theme" "$HOME/.cache/logo-palette" \
         "$HOME/.local/share/fastfetch-ascii-art-terminal-theme/live"
  rm -f "$HOME"/.cache/{fastfetch-logo-index,fastfetch-logo-current-name,fastfetch-logo-current.txt,logo-last-drop}
  say "removed  settings, state, caches and extended pictures (--purge)"
fi
say "Done. Logos, photos, wallpapers and backups were kept$( [ "$PURGE" = 1 ] || echo "; so were your settings (--purge removes them)")."
