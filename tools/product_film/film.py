#!/usr/bin/env python3
"""Builds the Syll product film from screen recordings (docs/product-film.md).

Usage: python3 tools/product_film/film.py <step>
  setup                 copy the page and its assets into the build folder, install puppeteer-core, fetch Inter
  frames [name ...]     convert the clips to 60 fps and cut the sequences in shots.json (all, or only those named)
  sheet CLIP START DUR  a strip of 14 frames of a clip, to find cut points (build/sheet.png)
  still 9.5,18.5,...    render single moments and lay them out in build/stills.png
  render [FROM TO]      render the frames (seconds; the whole film without arguments)
  music                 synthesize the soundtrack
  encode                write Syll-product-film.mp4 (social media)
  landing               write Syll-product-film-landing.mp4: the same film from "Meet Syll." on (after render)
  all                   setup, frames, music, render, encode, landing

The recordings stay out of git: they live in $SYLL_FILM_DIR (default ~/Movies/syll-marketing)/clips.
"""
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
HOME = Path(os.environ.get("SYLL_FILM_DIR", Path.home() / "Movies/syll-marketing"))
CLIPS, BUILD = HOME / "clips", HOME / "build"
LENGTH, FPS, WORKERS = 68.5, 60, 6  # LENGTH also in music.py
LANDING_START, LANDING_TEXT = 9.5, (21.4, 23.5)  # where the landing cut begins; the seconds whose text differs in it
INTER = "https://github.com/google/fonts/raw/main/ofl/inter/Inter%5Bopsz,wght%5D.ttf"
FF = ["ffmpeg", "-v", "error", "-y"]


def run(*cmd, **kw):
    subprocess.run([str(c) for c in cmd], check=True, **kw)


def page():
    BUILD.mkdir(parents=True, exist_ok=True)
    for name in ("film.html", "shoot.js", "syllie.png"):
        shutil.copy(HERE / name, BUILD / name)


def setup():
    page()
    assets = REPO / "Syll/Resources/Assets.xcassets"
    shutil.copy(assets / "AppIcon.appiconset/AppIcon-1024.png", BUILD / "icon.png")
    shutil.copy(assets / "PuzzleDemo.imageset/whale-demo.jpg", BUILD / "whale.jpg")
    if not (BUILD / "Inter.ttf").exists():
        run("curl", "-sSfL", "-o", BUILD / "Inter.ttf", INTER)
    if not (BUILD / "node_modules/puppeteer-core").exists():
        (BUILD / "package.json").write_text('{"private":true}')
        run("npm", "i", "puppeteer-core", cwd=BUILD)


def constant(clip):
    """simctl records a variable frame rate, which shifts every cut point: work on a 60 fps copy."""
    out, src = BUILD / f"cfr/{clip}.mp4", CLIPS / f"{clip}.mp4"
    if not out.exists() or out.stat().st_mtime < src.stat().st_mtime:
        out.parent.mkdir(parents=True, exist_ok=True)
        run(*FF, "-i", src, "-vf", "fps=60,scale=804:-2", "-c:v", "h264_videotoolbox", "-b:v", "30M", "-an", out)
    return out


def frames(*names):
    shots = {k: v for k, v in json.loads((HERE / "shots.json").read_text()).items() if k != "_"}
    for name in names or shots:
        clip, start, length = shots[name]
        folder = BUILD / "f" / name
        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir(parents=True)
        run(*FF, "-ss", start, "-t", length, "-i", constant(clip), "-vf", "fps=60", "-q:v", 2, folder / "%04d.jpg")
    shutil.copytree(CLIPS / "lang", BUILD / "f/lang", dirs_exist_ok=True)
    counts = {name: len(list((BUILD / "f" / name).glob("*.jpg"))) for name in shots}
    (BUILD / "frames.js").write_text(f"const N={json.dumps(counts)};\n")
    print(counts)


def sheet(clip, start, length):
    run(*FF, "-ss", start, "-t", length, "-i", constant(clip), "-vf", f"fps=14/{length},scale=200:-1,tile=14x1",
        "-frames:v", 1, BUILD / "sheet.png")
    print(BUILD / "sheet.png")


def still(times):
    page()
    shutil.rmtree(BUILD / "stills", ignore_errors=True)
    (BUILD / "stills").mkdir()
    run("node", "shoot.js", "still", times, cwd=BUILD)
    rows = -(-len(times.split(",")) // 4)
    run(*FF, "-framerate", 1, "-i", BUILD / "stills/%03d.jpg", "-vf", f"scale=640:-1,tile=4x{rows}", "-frames:v", 1, BUILD / "stills.png")
    print(BUILD / "stills.png")


def render(start=0, end=LENGTH, cut=""):
    page()
    (BUILD / (cut or "out")).mkdir(exist_ok=True)
    first, last = int(float(start) * FPS), int(float(end) * FPS)
    jobs = [subprocess.Popen(["node", "shoot.js", "frames", str(first), str(last)], cwd=BUILD,
                             env={**os.environ, "W": str(w + 1), "N": str(WORKERS), "CUT": cut}) for w in range(WORKERS)]
    if any([job.wait() for job in jobs]):
        sys.exit("a render worker failed")


def music():
    raw = BUILD / "music_raw.wav"
    run(sys.executable, HERE / "music.py", raw)
    run(*FF, "-i", raw, "-af", "loudnorm=I=-15:TP=-1.5:LRA=11,aresample=48000", BUILD / "music.wav")


def encode():
    missing = [i for i in range(round(LENGTH * FPS)) if not (BUILD / f"out/{i:05d}.jpg").exists()]
    if missing:
        sys.exit(f"{len(missing)} frames missing, first at {missing[0] / FPS:.2f}s: run render")
    write(HOME / "Syll-product-film.mp4", BUILD / "out", LENGTH, ["-i", BUILD / "music.wav"])


def landing():
    shutil.rmtree(BUILD / "landing", ignore_errors=True)
    render(*LANDING_TEXT, cut="landing")
    folder, first = BUILD / "landing-frames", round(LANDING_START * FPS)
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir()
    for i in range(first, round(LENGTH * FPS)):
        own = BUILD / f"landing/{i:05d}.jpg"
        (folder / f"{i - first:05d}.jpg").symlink_to(own if own.exists() else BUILD / f"out/{i:05d}.jpg")
    write(HOME / "Syll-product-film-landing.mp4", folder, LENGTH - LANDING_START,
          ["-ss", LANDING_START, "-i", BUILD / "music.wav", "-af", "afade=t=in:d=0.02"])


def write(out, folder, length, sound):
    run(*FF, "-framerate", FPS, "-i", folder / "%05d.jpg", *sound, "-t", length,
        "-vf", "scale=1920:1080:flags=lanczos:out_color_matrix=bt709:out_range=tv,format=yuv420p",
        "-c:v", "libx264", "-preset", "slow", "-crf", 16, "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
        "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", out)
    print(out)


def everything():
    for step in (setup, frames, music, render, encode, landing):
        print("==", step.__name__)
        step()


STEPS = {"setup": setup, "frames": frames, "sheet": sheet, "still": still, "render": render, "music": music, "encode": encode, "landing": landing, "all": everything}

if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] not in STEPS:
        sys.exit(__doc__)
    STEPS[sys.argv[1]](*sys.argv[2:])
