#!/bin/bash
# run_iphone.sh <apps> <name>: three rounds of the named apps with the
# benchmark's own iPhone harness (tools/bench2_iphone.py: XCTest's measures,
# five times per test), on the iPhone whose id is in DEVICE. Run it from the
# benchmark's checkout, after building the test runner. APPS_DIR holds one
# signed <app>.app per framework; the rows go to results/ios2/raw/<name>.jsonl.
#
#   DEVICE=<iPhone id> APPS_DIR=<folder> <this folder>/tool/run_iphone.sh dartnative,flutter,nshrust,reactnative iphone
#
# POINTS are the tap positions, in points: the Log in button, the eye button,
# the Activity tab, and the filter chips' row and centres. The default is the
# iPhone 16 Pro's 402 x 874 screen; set POINTS for another iPhone.
set -eu
APPS=$1
NAME=$2
: "${DEVICE:?set DEVICE to the iPhone's id (xcrun devicectl list devices)}"
: "${APPS_DIR:?set APPS_DIR to the folder of signed apps}"
export POINTS=${POINTS:-'{"LOGIN":"310,780","EYE":"271,90","TAB":"122,816","CHIP_Y":"202","CHIP_X":"36,107,196,304"}'}
python3 tools/bench2_iphone.py --device "$DEVICE" --apps-dir "$APPS_DIR" --apps "$APPS" --rounds 3 --out "$NAME"
