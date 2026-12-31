#!/bin/bash
# fonts.sh [benchmark checkout]: copies the benchmark's fonts into the app.
# Run once before building. With this folder at apps/swift of a checkout, it
# needs no path.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
FROM=${1:-$HERE/../..}/assets/fonts
[ -d "$FROM" ] || { echo "No fonts in $FROM. Usage: fonts.sh <path to a checkout of saldoa-mobile-bench>"; exit 1; }
mkdir -p "$HERE/Saldoa/Fonts"
cp "$FROM"/*.ttf "$HERE/Saldoa/Fonts/"
