#!/bin/bash
# fonts.sh [benchmark checkout]: copies the benchmark's fonts into the apps,
# under the names Android asks of a resource. Run once before building. With
# this folder at apps/kotlin of a checkout, it needs no path.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
FROM=${1:-$HERE/../..}/assets/fonts
[ -d "$FROM" ] || { echo "No fonts in $FROM. Usage: fonts.sh <path to a checkout of saldoa-mobile-bench>"; exit 1; }
TO=$HERE/shared/res/font
mkdir -p "$TO"
copy() { cp "$FROM/$1" "$TO/$2.ttf"; }
copy Geist-Regular.ttf geist_regular
copy Geist-Medium.ttf geist_medium
copy Geist-SemiBold.ttf geist_semibold
copy GeistMono-Regular.ttf geistmono_regular
copy GeistMono-Medium.ttf geistmono_medium
copy GeistMono-SemiBold.ttf geistmono_semibold
copy SourceSerif4Display-Regular.ttf serif_regular
copy SourceSerif4Display-It.ttf serif_italic
copy SaldoaIcons.ttf icons
