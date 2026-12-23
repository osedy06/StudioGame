#!/bin/sh
# PROTOTYPE - NOT FOR PRODUCTION
# Rebuilds vendor/pixelfx.js from a checkout of https://github.com/patch-gg/pixelfx
# (pinned commit a84159688af3ca37a4be05a0d422b94451b2e24e). Needs esbuild (npm i esbuild).
# Usage: tools/build_pixelfx.sh /path/to/pixelfx [path/to/esbuild]
set -e
SRC="$1"; ESB="${2:-esbuild}"; HERE="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"; sed "s#PFX/#$SRC/#g" "$HERE/tools/pixelfx-entry.js" > "$TMP/entry.js"
{ echo "/* PROTOTYPE - NOT FOR PRODUCTION"
  echo " * pixelfx, https://github.com/patch-gg/pixelfx at commit a84159688af3ca37a4be05a0d422b94451b2e24e"
  echo " * Bundled unmodified (core + 13 effects listed in tools/pixelfx-entry.js) with esbuild."
  echo " * Its gallery font (gallery/fonts, not MIT) is NOT included."
  echo " *"; sed 's/^/ * /' "$SRC/LICENSE"; echo " *"; sed 's/^/ * /' "$SRC/NOTICE.md"
  echo " *"; echo " * Sprite Fusion pixel art VFX: MIT License, Copyright (c) 2026 Hugo Duprez."
  echo " * Hollow Crown: MIT License, Copyright (c) 2026 rehan-remade. */"
  "$ESB" "$TMP/entry.js" --bundle --format=iife --global-name=PFX --minify --legal-comments=none
} > "$HERE/vendor/pixelfx.js"
rm -rf "$TMP"; echo "wrote vendor/pixelfx.js"
