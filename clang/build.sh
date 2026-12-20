#!/usr/bin/env bash
# The control build: stock Lean's C compiled by Leaner's clang (no LTO, the toolchain's own runtime), `lake build` options pass through.
set -euo pipefail
cd "$(dirname "$0")"
export H=${H:?set H to a Leaner checkout}
nix develop "$H" -c bash -c 'cc=$(cd ../leaner && lake -Kleaner="$H" query leanercc -K lto=0 -K leanrt=off) && LEAN_CC=$cc/bin/leaner-cc exec lake build "$@"' _ "$@"
