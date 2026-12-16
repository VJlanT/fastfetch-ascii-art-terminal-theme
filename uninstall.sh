#!/usr/bin/env bash
# Remove fastfetch-ascii-art-terminal-theme. Your logos (~/.config/fastfetch/logos), photos
# (~/Pictures/logos-in) and the backups made by install.sh
# (~/.local/share/fastfetch-ascii-art-terminal-theme/backups) are kept, and so is
# ~/Pictures/logo-wallpapers.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
say() { printf '%s\n' "$*"; }

remove() {  # remove TARGET if it is our link, or an unchanged copy of SOURCE
  local src="$1" dst="$2"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then rm "$dst"; say "removed  $dst"
  elif [ -f "$dst" ] && cmp -s "$src" "$dst"; then rm "$dst"; say "removed  $dst"
  elif [ -e "$dst" ]; then say "kept     $dst (changed since install)"; fi
}

if systemctl --user show-environment >/dev/null 2>&1; then
  command -v liv >/dev/null && liv slideshow off >/dev/null 2>&1
  systemctl --user disable --now logo-convert.path logo-wallpapers.path wall.timer >/dev/null 2>&1 || true
  for f in "$REPO"/systemd/*; do remove "$f" "$HOME/.config/systemd/user/$(basename "$f")"; done
  systemctl --user daemon-reload || true
fi
for f in "$REPO"/bin/*; do
  [ -f "$f" ] || continue
  remove "$f" "$HOME/.local/lib/living-ascii/$(basename "$f")"
  remove "$f" "$HOME/.local/bin/$(basename "$f")"            # liv (and names from before it)
done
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
if [ -f "$HOME/.local/share/applications/living-ascii-sidebar.desktop" ] || [ -f "$HOME/.local/share/applications/wall-panel.desktop" ]; then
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
say "Done. Logos, photos and backups were kept."
