#!/usr/bin/env python3
"""app_size.py: the room each installed app takes on the phone, in bytes.

    SERIAL=<adb serial> python3 app_size.py --apps dartnative,flutter,nshrust,reactnative,views --out sizes.json

It adds up what Android keeps of an app when it installs it: the app's file ("file"), the parts it is split into if it is, and the native
libraries Android unpacks beside it ("unpacked"), which an app that keeps them compressed in its file has. The code Android compiles on the
phone later is not in it: a computer cannot read it, and it changes with use. table.py takes the result as --size. Needs Python 3 alone."""
import argparse, json, os, posixpath, re, subprocess

a = argparse.ArgumentParser(); a.add_argument("--apps", required=True); a.add_argument("--out", required=True); a = a.parse_args()
ADB = [os.path.expanduser("~/Library/Android/sdk/platform-tools/adb"), "-s", os.environ["SERIAL"], "shell"]


def phone(command): return subprocess.run(ADB + [command], capture_output=True, text=True, stdin=subprocess.DEVNULL).stdout.replace("\r", "")
def package(app): return "com.saldoa.bench.whisker" if app == "whisker" else f"in.saldoa.bench.{app}"


sizes = {}
for app in a.apps.split(","):
    files = re.findall(r"^package:(.+)$", phone(f"pm path {package(app)}"), re.M)
    if not files: raise SystemExit(f"{app} is not installed")
    size = lambda path: sum(int(n) for n in re.findall(r"^-\S+ +\d+ +\S+ +\S+ +(\d+) ", phone(f"ls -lR {path}"), re.M))
    sizes[app] = {"file": sum(map(size, files)), "unpacked": size(posixpath.dirname(files[0]) + "/lib")}
    print(f"{app:12} {sum(sizes[app].values()) / 1e6:6.1f} MB  {sizes[app]}")
json.dump(sizes, open(a.out, "w"), indent=1)
