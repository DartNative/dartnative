#!/bin/bash
# run.sh <apps> <name>: six rounds of the named apps with the benchmark's own
# Android harness, on the phone whose adb serial is in SERIAL. Run it from the
# benchmark's checkout; the rows go to results/android2/raw/<name>.jsonl.
#
#   SERIAL=<adb serial> <this folder>/tool/run.sh flutter,nshrust,reactnative contenders
#   SERIAL=<adb serial> <this folder>/tool/run.sh dartnative dartnative
#
# POINTS are the tap positions, in pixels: the Log in button, the eye button,
# the Activity tab and the four filter chips. The default is the Xiaomi 11 Lite
# 5G NE's 1080 x 2400 screen; set POINTS for another phone.
set -eu
APPS=$1
NAME=$2
: "${SERIAL:?set SERIAL to the phone's adb serial}"
POINTS=${POINTS:-'{"LOG_IN":[849,2188],"EYE":[715,185],"TAB_ACTIVITY":[328,2270],"CHIPS":[[295,485],[540,485],[831,485],[101,485]]}'}
# Portrait for the whole run.
adb -s "$SERIAL" shell "cmd window user-rotation lock 0"
SERIAL=$SERIAL POINTS=$POINTS python3 tools/bench2_android.py --apps "$APPS" --rounds 6 --kind phone --out "$NAME"
