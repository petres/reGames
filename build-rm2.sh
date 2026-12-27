#!/bin/bash
# The reMarkable 2 build (32-bit ARM), without Docker: pixi's Go, and Qt 6's rcc (RCC=..., or remarkAI's pixi env next to this repo, from a worktree too).
#   ./build-rm2.sh       dist/rm2/gamespaperkit (the tablet), dist/pc/gamespaperkit (this machine, for tests)
# This branch builds a second app beside "Games", to try the new look: "remarkGames", id gamespaperkit, with its own data and
# settings folders; the saves of "Games" stay untouched and are not copied over.
set -euo pipefail
cd "$(dirname "$0")"
RCC=${RCC:-$(git rev-parse --git-common-dir)/../../remarkAI/.pixi/envs/default/lib/qt6/rcc}
go() { CGO_ENABLED=0 GOTOOLCHAIN=local GOPROXY=off nice -n 10 pixi exec --spec 'go>=1.25' go "$@"; }
# The two generated files, from upstream's own generator.
bash build.sh gen
for t in rm2 pc; do
  out=dist/$t/gamespaperkit; rm -rf "$out"; mkdir -p "$out/backend" "$out/licenses"
  cp icon.png manifest.json "$out/"
  cp LICENSE THIRD-PARTY.md games/wordlists/LICENSE-* shell/fonts/Inter-OFL.txt shell/fonts/SourceSerif4-OFL.txt "$out/licenses/"
  cp games/chess/blunder/LICENSE "$out/licenses/LICENSE-blunder"; cp games/chess/pieces/LICENSE.md "$out/licenses/LICENSE-chess-pieces.md"
  "$RCC" --binary -o "$out/resources.rcc" application.qrc
  if [ $t = rm2 ]; then export GOARCH=arm GOARM=7; else export GOARCH=arm64; unset GOARM; fi
  GOOS=linux go build -trimpath -buildvcs=false -ldflags "-s -w -X main.appVersion=$(cat VERSION)" -o "$out/backend/entry" ./helper
  echo "built $out: $(du -sh "$out" | cut -f1)"
done
