#!/bin/bash
# measure.sh <name> <app,app,...>: measures installed apps on an Android phone, with everything the results image shows.
# Run it from a checkout of the benchmark (branch v3) that has analyze3_android.patch applied:
#
#   SERIAL=<adb serial> <this folder>/measure.sh myphone dartnative,flutter,nshrust,reactnative,views
#
# The parts, each a script of the benchmark but for the third:
#   main     tools/v3/bench3_android.py: timed, first tap and filmed runs           -> <name>-main
#   drag     the same script's slow drags, with Android's pointer location on       -> <name>-drag
#   films    launch_films.py (this folder): more filmed launches                    -> <name>-films
#   earlier  tools/bench2_android.py: launch time, P95 and CPU                      -> <name>-earlier
# The first three write results/v3/android/raw/<name>-<part>-samples.jsonl, the last results/android2/raw/<name>-earlier.jsonl.
# table.py turns them into the table and the image's numbers. A name that was used before is refused.
#
# Settings, all optional:
#   ROUNDS=3           rounds of main and drag          FILMS=6      rounds of films
#   EARLIER_ROUNDS=6   rounds of earlier                PARTS="main drag films earlier"
#   HZ=90              the display's refresh rate       KEEP=1       keep the traces and films (gigabytes)
#   PYTHON=python3     with perfetto, numpy, pillow and matplotlib
#   DENSITY=352        the density main, drag and films run at, the benchmark's own (its tap positions are for it)
#   EARLIER_DENSITY=   the density earlier runs at; empty for the phone's own
#   POINTS, EARLIER_POINTS   tap positions in pixels as JSON, see below. POINTS empty: the benchmark's own.
set -u
NAME=${1:?name of the run}; APPS=${2:?apps, with commas}
: "${SERIAL:?set SERIAL to the adb serial of the phone}"
ROUNDS=${ROUNDS:-3}; FILMS=${FILMS:-6}; EARLIER_ROUNDS=${EARLIER_ROUNDS:-6}; PARTS=${PARTS:-main drag films earlier}
HZ=${HZ:-90}; DENSITY=${DENSITY:-352}; EARLIER_DENSITY=${EARLIER_DENSITY:-}; PYTHON=${PYTHON:-python3}
# The Xiaomi 11 Lite 5G NE's own density (440): the Log in button, the eye button, the Activity tab, the four filters.
XIAOMI='{"LOG_IN":[849,2188],"EYE":[715,185],"TAB_ACTIVITY":[328,2270],"CHIPS":[[295,485],[540,485],[831,485],[101,485]]}'
EARLIER_POINTS=${EARLIER_POINTS:-$XIAOMI}
HERE=$(cd "$(dirname "$0")" && pwd)
ADB=$HOME/Library/Android/sdk/platform-tools/adb  # where the benchmark's scripts look for it
RAW=results/v3/android/raw; DATA=results/v3/android/data; RAW2=results/android2/raw
phone() { "$ADB" -s "$SERIAL" shell "$@" < /dev/null; }
setting() { phone settings get "$1" "$2" | tr -d '\r'; }
package() { if [ "$1" = whisker ]; then echo com.saldoa.bench.whisker; else echo "in.saldoa.bench.$1"; fi; }
stop() { echo "measure.sh: $*" >&2; exit 1; }
has() { [[ " $PARTS " == *" $1 "* ]]; }

[ -f tools/v3/bench3_android.py ] || stop "run it from the benchmark's checkout, branch v3"
[ -x "$ADB" ] || stop "no adb at $ADB"
grep -q content_stays_ms tools/v3/analyze3_android.py || stop "apply the patch first: git apply $HERE/analyze3_android.patch"
phone 'test -x /data/local/tmp/touchplay' || stop "build tools/touchplay and push it to the phone (its README says how)"
INSTALLED=$(phone pm list packages | tr -d '\r')
grep -qx package:in.saldoa.bench.keepawake <<< "$INSTALLED" || stop "install tools/keepawake/keepawake.apk"
for app in ${APPS//,/ }; do grep -qx "package:$(package "$app")" <<< "$INSTALLED" || stop "$app is not installed"; done
for f in "$RAW/$NAME"-{main,drag,films}-runs.jsonl "$RAW2/$NAME-earlier.jsonl"; do [ -e "$f" ] && stop "$f is there already: choose another name"; done
[ -d /tmp/saldoa-devlock ] && stop "another run holds the phone; if none does, remove the folder /tmp/saldoa-devlock"

# The phone's own settings, put back at the end.
OLD_DENSITY=$(phone wm density | sed -n 's/.*Override density: //p' | tr -d '\r')
TURN=$(setting system accelerometer_rotation); LIGHT=$(setting system screen_brightness); LIGHT_MODE=$(setting system screen_brightness_mode)
AIRPLANE=$(setting global airplane_mode_on); POINTER=$(setting system pointer_location); QUIET=$(setting global zen_mode)
density() { if [ -n "$1" ]; then phone wm density "$1"; else phone wm density reset; fi; }
back() {
  density "$OLD_DENSITY"
  phone "wm fixed-to-user-rotation default; settings put system accelerometer_rotation $TURN"
  phone "settings put system screen_brightness $LIGHT; settings put system screen_brightness_mode $LIGHT_MODE"
  if [ "$POINTER" = 1 ]; then phone settings put system pointer_location 1; else phone settings put system pointer_location 0; fi
  if [ "$AIRPLANE" != 1 ]; then phone cmd connectivity airplane-mode disable; fi
  if [ "$QUIET" = 0 ]; then phone cmd notification set_dnd off; fi
}
trap back EXIT; trap 'exit 130' INT TERM
phone "input keyevent KEYCODE_WAKEUP; settings put system screen_brightness_mode 0"
phone "wm fixed-to-user-rotation enabled; settings put system accelerometer_rotation 0; wm user-rotation lock 0"

export SERIAL INPUT=touch REFRESH_HZ=$HZ
SCREEN_H=$(phone wm size | tail -1 | tr -d '\r' | sed 's/.*x//'); export SCREEN_H
mkdir -p "$RAW" "$DATA/iqoo-ref" "$RAW2"
for app in ${APPS//,/ }; do phone cmd package compile -m speed -f "$(package "$app")" > /dev/null; done
density "$DENSITY"
if has main || has films; then  # the Welcome screen at rest: the analyzer finds the content of a filmed launch with it
  for app in ${APPS//,/ }; do
    p=$(package "$app")
    phone "am force-stop $p; monkey -p $p -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1; sleep 4"
    "$ADB" -s "$SERIAL" exec-out screencap -p > "$DATA/iqoo-ref/$app-1welcome.png"
    phone am force-stop "$p"
  done
fi

part() {  # part <main|drag|films> <script and its arguments>
  local out=$NAME-$1 log=$RAW/$NAME-$1-console.log; shift
  echo "$(date +%H:%M) $out"
  "$PYTHON" -u "$@" --apps "$APPS" --out "$out" > "$log" 2>&1 || { tail -5 "$log"; return 1; }
  "$PYTHON" tools/v3/analyze3_android.py "$out" --jobs 4 > /dev/null 2>> "$log"
  if [ -z "${KEEP:-}" ]; then rm -f "${DATA:?}/${out:?}"/*.pb "${DATA:?}/${out:?}"/*.mp4; fi
  echo "  $(grep -c . "$RAW/$out-samples.jsonl") runs in $RAW/$out-samples.jsonl"
}
if has main; then part main tools/v3/bench3_android.py --rounds "$ROUNDS" --seed 7 --no-warmup; fi
if has drag; then
  phone settings put system pointer_location 1
  part drag tools/v3/bench3_android.py --phase drag --rounds "$ROUNDS" --seed 7
  phone settings put system pointer_location 0
fi
if has films; then part films "$HERE/launch_films.py" --rounds "$FILMS" --seed 7 --no-warmup --kinds recorded; fi
if has earlier; then
  density "${EARLIER_DENSITY:-$OLD_DENSITY}"
  echo "$(date +%H:%M) $NAME-earlier"
  env -u INPUT HZ="$HZ" POINTS="$EARLIER_POINTS" "$PYTHON" -u tools/bench2_android.py --apps "$APPS" --rounds "$EARLIER_ROUNDS" \
    --kind phone --out "$NAME-earlier" > "$RAW2/$NAME-earlier-console.log" 2>&1 || tail -5 "$RAW2/$NAME-earlier-console.log"
  echo "  $(grep -c . "$RAW2/$NAME-earlier.jsonl") runs in $RAW2/$NAME-earlier.jsonl"
fi
echo "$(date +%H:%M) done"
