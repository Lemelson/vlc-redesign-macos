#!/bin/bash
# Syncs the standalone showcase & Swift module repository (Lemelson/vlc-redesign-mac)
# from the full VLC fork publish checkout (Lemelson/vlc-redesign-macos).
# Usage:
#   .github/sync-standalone.sh                 # sync code, docs, media, README
#   .github/sync-standalone.sh --release v1.0.4 # also mirror a GitHub release tag + assets
set -euo pipefail

SRC="$(cd "$(dirname "$0")/.." && pwd)"
WORK="/tmp/vlc-redesign-mac-sync"
rm -rf "$WORK"
git clone https://github.com/Lemelson/vlc-redesign-mac.git "$WORK"

# Clean tracked content except .git
find "$WORK" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +

cp "$SRC/COPYING" "$SRC/COPYING.LIB" "$SRC/AGENTS.md" "$SRC/CLAUDE.md" "$WORK/"
cp -R "$SRC/.github/media" "$WORK/media"
mkdir -p "$WORK/modules/gui"
cp -R "$SRC/modules/gui/macosx_redesign" "$WORK/modules/gui/macosx_redesign"
cp -R "$SRC/redesign" "$WORK/redesign"

python3 - "$SRC/.github/README.md" "$WORK/README.md" <<'PY'
import sys
src_path, dst_path = sys.argv[1], sys.argv[2]
with open(src_path) as f:
    txt = f.read()

# Replace fork banner with standalone banner
fork_banner = "> **Standalone Swift repository (non-fork):** [`Lemelson/vlc-redesign-mac`](https://github.com/Lemelson/vlc-redesign-mac) — lightweight mirror with the SwiftUI/AppKit module, docs, media, and releases (kept in sync with this full VLC 4 source fork)."
standalone_banner = "> **Full VLC 4 engine fork:** [`Lemelson/vlc-redesign-macos`](https://github.com/Lemelson/vlc-redesign-macos) — complete VideoLAN VLC 4 source tree (for building the C engine from source and hosting the Sparkle update feed). Both repositories stay in sync."
if fork_banner in txt:
    txt = txt.replace(fork_banner, standalone_banner, 1)

# Fix relative paths from .github/README.md -> root README.md
txt = txt.replace("](../redesign/", "](redesign/")
txt = txt.replace("](../AGENTS.md)", "](AGENTS.md)")
txt = txt.replace("](../COPYING)", "](COPYING)")
txt = txt.replace('href="../COPYING"', 'href="COPYING"')
txt = txt.replace("](../COPYING.LIB)", "](COPYING.LIB)")
txt = txt.replace("](../README.md)", "](https://github.com/Lemelson/vlc-redesign-macos/blob/macos-redesign/README.md)")
txt = txt.replace("github.com/Lemelson/vlc-redesign-macos/releases", "github.com/Lemelson/vlc-redesign-mac/releases")
txt = txt.replace("shields.io/github/v/release/Lemelson/vlc-redesign-macos", "shields.io/github/v/release/Lemelson/vlc-redesign-mac")
txt = txt.replace("shields.io/github/downloads/Lemelson/vlc-redesign-macos", "shields.io/github/downloads/Lemelson/vlc-redesign-mac")

with open(dst_path, "w") as f:
    f.write(txt)
PY

cd "$WORK"
git add -A
if ! git diff --cached --quiet; then
  SHORT_SHA="$(git -C "$SRC" rev-parse --short HEAD)"
  git commit -m "Sync from vlc-redesign-macos ($SHORT_SHA)"
  git push origin main
  echo "Synced main branch to Lemelson/vlc-redesign-mac"
else
  echo "Standalone repo already up to date"
fi

if [[ "${1:-}" == "--release" && -n "${2:-}" ]]; then
  TAG="$2"
  TMPREL="/tmp/vlc-rel-$TAG"
  rm -rf "$TMPREL" && mkdir -p "$TMPREL"
  gh release download "$TAG" --repo Lemelson/vlc-redesign-macos -D "$TMPREL"
  BODY="$(gh release view "$TAG" --repo Lemelson/vlc-redesign-macos --json body -q .body)"
  TITLE="$(gh release view "$TAG" --repo Lemelson/vlc-redesign-macos --json name -q .name)"
  gh release create "$TAG" "$TMPREL"/* --repo Lemelson/vlc-redesign-mac --title "$TITLE" --notes "$BODY"
  rm -rf "$TMPREL"
  echo "Mirrored release $TAG to Lemelson/vlc-redesign-mac"
fi
rm -rf "$WORK"
