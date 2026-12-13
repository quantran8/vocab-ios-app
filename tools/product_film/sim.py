#!/usr/bin/env python3
"""Drives Syll on the booted simulator and records it for the product film (docs/product-film.md).

Needs AXe (brew install cameroncooke/axe/axe) and a simulator build of Syll (run it once from Xcode).

Usage: python3 tools/product_film/sim.py <command>
  launch                restart the app against https://api.syll.me with a clean status bar
  rec NAME / stop       record clips/NAME.mp4 (no sound)
  lang NAME             pick the app language by its own name ("Español"), then launch again
  skipto WORD [LOCALE]  from a lesson's opening, skip questions up to WORD's Learn card and save clips/lang/LOCALE.png
  do STEP ...           run steps in order, then list what is on screen and save a screenshot (sim/now.png):
     L:label  tap by VoiceOver label     P:x,y   tap a point          S:2      wait seconds
     T:text   type with the keyboard     W:word  tap letters in order X        take placed letters back
     C        Check, then Continue       N       Continue             D:x,y,x,y  scroll slowly
     F:x,y,x,y  drag a thing the way a hand does: an arc and a small overshoot (the speed comes in film.html)
     G:a|b    try options until right    R:text  record, the Mac reads text aloud, wait for the score

Leaving a session with "Leave without saving", or relaunching, commits nothing to the account.
"""
import json
import math
import os
import re
import signal
import subprocess
import sys
import time
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
HOME = Path(os.environ.get("SYLL_FILM_DIR", Path.home() / "Movies/syll-marketing"))
CLIPS, STATE = HOME / "clips", HOME / "sim"
APP = "com.visiongroup.syll"
API = os.environ.get("VOCABFLOW_API_URL", "https://api.syll.me/")


def out(*cmd):
    return subprocess.run([str(c) for c in cmd], capture_output=True, text=True)


def booted():
    for udid in re.findall(r"\(([0-9A-F-]{36})\) \(Booted\)", out("xcrun", "simctl", "list", "devices", "booted").stdout):
        if out("xcrun", "simctl", "get_app_container", udid, APP).returncode == 0:
            return udid
    sys.exit("No booted simulator has Syll: run it once from Xcode.")


def strings(key):
    entry = json.loads((REPO / "Syll/Resources/Localizable.xcstrings").read_text())["strings"].get(key, {})
    return {key} | {v["stringUnit"]["value"] for v in entry.get("localizations", {}).values() if "stringUnit" in v}


def ui():
    """(type, label, value, [x, y, w, h]) of what is on screen; a cover's own elements come last."""
    tree, found = json.loads(out("axe", "describe-ui", "--udid", U).stdout), []

    def walk(node):
        box = [float(n) for n in re.findall(r"-?[\d.]+", str(node.get("AXFrame") or ""))]
        label = re.sub("[‎‏⁦-⁩]", "", node.get("AXLabel") or "")
        if len(box) == 4 and -5 < box[1] < 870 and (label or node.get("AXValue")) and node.get("type") not in ("Image", "Application", "Group"):
            found.append((node["type"], label, node.get("AXValue"), box))
        for child in node.get("children", []):
            walk(child)

    for node in tree if isinstance(tree, list) else [tree]:
        walk(node)
    return found


def point(x, y):
    out("axe", "tap", "-x", round(x), "-y", round(y), "--udid", U)


def center(box):
    point(box[0] + box[2] / 2, box[1] + box[3] / 2)


def find(labels, screen=None):
    """The last match, so a cover wins over the screen it hides."""
    labels = {labels} if isinstance(labels, str) else labels
    hits = [b for t, l, _, b in screen or ui() if t in ("Button", "Link", "TextField", "RadioButton")
            and (l in labels or re.split("[,،]", l)[0].strip() in labels)]
    return hits[-1] if hits else None


def tap(labels, tries=6):
    for _ in range(tries):
        box = find(labels)
        if box:
            center(box)
            return True
        time.sleep(.5)
    print("NOT FOUND", labels)
    return False


def swipe(a, b, seconds=.5):
    out("axe", "swipe", "--start-x", 385, "--start-y", a, "--end-x", 385, "--end-y", b, "--duration", seconds, "--udid", U)
    time.sleep(1)


def hand(x1, y1, x2, y2, seconds=3.2, bow=46):
    """A straight drag looks robotic on film: this one bows sideways, overshoots a little and settles. axe moves at an even
    speed whatever the points, so it is slow on purpose: film.html (`reach`) replays it with a hand's quick start and soft stop."""
    def ease(k):  # minimum jerk: how a hand speeds up and slows down
        k = max(0, min(1, k))
        return k ** 3 * (10 - 15 * k + 6 * k * k)

    length = math.hypot(x2 - x1, y2 - y1)
    ux, uy = (x2 - x1) / length, (y2 - y1) / length
    points, count = [], 90
    for i in range(count + 1):
        t = i / count
        go = ease((t - .10) / .58)                                   # rest, then the reach
        over = 11 * (ease((t - .48) / .20) - ease((t - .72) / .20))  # past the target and back
        side = bow * math.sin(math.pi * go) ** 1.2 + 1.3 * math.sin(t * 23) * (1 - go) * go * 4
        along = length * go + over
        point = f"{x1 + ux * along - uy * side:.1f},{y1 + uy * along + ux * side:.1f}"
        if not points or points[-1] != point:  # axe refuses a point twice in a row
            points.append(point)
    return out("axe", "draw", *points, "--duration", seconds, "--udid", U)


def letters(screen):
    return [(l, b) for t, l, _, b in screen if t == "Button" and len(l) == 1]


def check():
    tap("Check")
    time.sleep(2.3)
    screen = ui()
    print("  =>", [l for t, l, _, b in screen if t == "StaticText" and b[1] > 560 and b[0] < 60][:1])
    if not find("Continue", screen):
        return False
    tap("Continue")
    time.sleep(2.2)
    return True


def do(*steps):
    for step in steps:
        kind, _, arg = step.partition(":")
        if kind == "L":
            tap(arg)
        elif kind == "P":
            point(*map(float, arg.split(",")))
        elif kind == "S":
            time.sleep(float(arg))
        elif kind == "T":
            out("axe", "type", arg, "--udid", U)
        elif kind == "D":
            x1, y1, x2, y2 = arg.split(",")
            out("axe", "drag", "--start-x", x1, "--start-y", y1, "--end-x", x2, "--end-y", y2, "--duration", 1.4, "--udid", U)
        elif kind == "F":
            failure = hand(*map(float, arg.split(","))).stderr
            if failure:
                sys.exit(failure)
        elif kind == "W":
            for letter in arg:
                boxes = [b for l, b in letters(ui()) if l == letter]
                if boxes:
                    center(max(boxes, key=lambda b: b[1]))  # the bank is below the placed letters
        elif kind == "X":
            for _ in range(15):
                placed = letters(ui())
                placed = [b for _, b in placed if b[1] < max(b[1] for _, b in placed) - 60]
                if not placed:
                    break
                center(placed[-1])
                time.sleep(.3)
        elif kind == "G":
            for option in arg.split("|"):
                if tap(option, tries=2) and check():
                    break
                tap("Try again", tries=2)
                time.sleep(1)
        elif kind == "R":
            tap("Start recording")
            time.sleep(1.2)
            subprocess.run(["say", "-v", "Samantha", "-r", "135", arg])
            time.sleep(5)
            if find("Stop recording"):
                tap("Stop recording")
                time.sleep(4)
        elif kind == "C":
            check()
        elif kind == "N":
            tap("Continue")
            time.sleep(2.2)
        else:
            sys.exit(f"unknown step {step}")
    for t, label, value, box in ui():
        print(t[:8].ljust(8), "|", label, "|", value, "|", *[round(n) for n in box])
    out("axe", "screenshot", "--udid", U, "--output", STATE / "now.png")
    print(STATE / "now.png")


def launch():
    out("xcrun", "simctl", "status_bar", U, "override", "--time", "9:41", "--batteryState", "charged", "--batteryLevel", 100,
        "--cellularBars", 4, "--wifiBars", 3)
    subprocess.run(["xcrun", "simctl", "launch", "--terminate-running-process", U, APP], check=True, stdout=subprocess.DEVNULL,
                   env={**os.environ, "SIMCTL_CHILD_VOCABFLOW_API_URL": API})
    for _ in range(25):  # splash and profile, until the tab bar is there
        time.sleep(1)
        if any(t == "RadioButton" for t, *_ in ui()):
            break
    time.sleep(2)


def rec(name):
    log = STATE / "rec.log"
    with open(log, "w") as f:
        process = subprocess.Popen(["xcrun", "simctl", "io", U, "recordVideo", "--codec=h264", "--force", str(CLIPS / f"{name}.mp4")],
                                   stdout=f, stderr=f, start_new_session=True)
    (STATE / "rec.pid").write_text(str(process.pid))
    while "Recording started" not in log.read_text():
        if process.poll() is not None:
            sys.exit(log.read_text())
        time.sleep(.1)


def stop():
    pid = int((STATE / "rec.pid").read_text())
    os.kill(pid, signal.SIGINT)
    while out("ps", "-p", pid).returncode == 0:
        time.sleep(.2)


def lang(name):
    launch()
    tap(strings("Profile"))
    time.sleep(2.5)
    tap(strings("Settings"))
    time.sleep(2.5)
    for pick in (strings("Language"), {name}):
        for _ in range(5):
            box = find(pick)
            if box and box[1] + box[3] < 860:
                center(box)
                break
            swipe(650, 450)
        else:
            sys.exit(f"not found: {pick}")
        time.sleep(2.5)
    launch()


def skipto(word, locale="en"):
    show, go, skip, known, start = map(strings, ("Show answer", "Continue", "Can’t speak now", "I know this meaning", "Start"))
    for _ in range(80):
        screen = ui()
        headings = [l.strip() for t, l, _, _ in screen if t == "Heading"]
        if find(known, screen):
            if word in headings:
                (CLIPS / "lang").mkdir(exist_ok=True)
                time.sleep(1)
                out("axe", "screenshot", "--udid", U, "--output", CLIPS / f"lang/{locale}.png")
                print("on", word)
                return
            center(find(go, screen))
        else:
            box = next((b for b in (find(s, screen) for s in (show, skip, start, go)) if b), None)
            if box:
                center(box)
        time.sleep(1.4)
    sys.exit(f"{word} never came: is it one of today's new words?")


COMMANDS = {"launch": launch, "rec": rec, "stop": stop, "lang": lang, "skipto": skipto, "do": do}

if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] not in COMMANDS:
        sys.exit(__doc__)
    STATE.mkdir(parents=True, exist_ok=True)
    CLIPS.mkdir(parents=True, exist_ok=True)
    U = booted()
    COMMANDS[sys.argv[1]](*sys.argv[2:])
