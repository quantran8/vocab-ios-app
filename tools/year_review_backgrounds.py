#!/usr/bin/env python3
"""The Year in Review Home card backgrounds (design/ui-design-mockup/ui-mockup.html 11.0), one per issue, into the asset catalog.

The art only. The year, numbers, stickers and button are drawn by `YearReviewHomeCard` on top, on a 342 × 320 grid, so
the art must keep that ratio and the safe zones of the brief (docs/year-in-review.md §6).

Each year's art is an AI image (prompt and source in docs/year-review/). Import it:
    python3 tools/year_review_backgrounds.py import 2027 docs/year-review/2027-source.png
It is centre-cropped to 342:320 and exported as JPEG @2x/@3x.

Until a year has its image, a placeholder of flat shapes and grain is drawn (needs Google Chrome):
    python3 tools/year_review_backgrounds.py placeholder
"""
import sys
import json
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "Syll/Resources/Assets.xcassets/YearReview"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 342, 320

# Per issue: ground, the circle with its postmark rings, the two arcs at the foot.
ISSUES = {
    "2027": dict(ground="#3E68DB", circle="#FF7559", rings="#FFF1EE", left="#FFD84A", right="#131217"),
    "2028": dict(ground="#1FA857", circle="#FFD84A", rings="#FFFBEA", left="#FF7559", right="#131217"),
}


def svg(c):
    rings = "".join(
        f'<circle cx="292" cy="58" r="{r}" stroke-width="{1 if k % 2 else 2}"/>' for k, r in enumerate([26, 46, 66, 86, 106, 126]))
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
  <defs>
    <filter id="grain"><feTurbulence type="fractalNoise" baseFrequency=".9" numOctaves="2" stitchTiles="stitch"/>
      <feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 .55 0"/></filter>
    <clipPath id="circle"><circle cx="292" cy="58" r="138"/></clipPath>
  </defs>
  <rect width="{W}" height="{H}" fill="{c["ground"]}"/>
  <circle cx="292" cy="58" r="138" fill="{c["circle"]}"/>
  <g clip-path="url(#circle)" fill="none" stroke="{c["rings"]}" stroke-opacity=".5">{rings}</g>
  <path d="M-40 {H} A200 200 0 0 1 200 150 L200 {H} Z" fill="{c["left"]}"/>
  <path d="M200 150 A200 200 0 0 1 380 {H} L200 {H} Z" fill="{c["right"]}"/>
  <rect width="{W}" height="{H}" filter="url(#grain)" opacity=".2" style="mix-blend-mode:multiply"/>
</svg>'''


def render(markup, scale, target):
    with tempfile.TemporaryDirectory() as tmp:
        page = Path(tmp) / "bg.html"
        page.write_text(f'<html><body style="margin:0">{markup}</body></html>')
        subprocess.run([CHROME, "--headless=new", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                        f"--window-size={W},{H}", f"--screenshot={target}", page.as_uri()],
                       check=True, capture_output=True)


def write_contents(folder, issue):
    images = [{"filename": f"home-{issue}@{scale}x.jpg", "idiom": "universal", "scale": f"{scale}x"} for scale in (2, 3)]
    (folder / "Contents.json").write_text(json.dumps({"images": images, "info": {"author": "xcode", "version": 1}}, indent=2) + "\n")


def import_art(issue, source):
    """Centre-crop the AI image to 342:320, then export @2x and @3x."""
    source = Path(source)
    size = subprocess.run(["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(source)], check=True, capture_output=True,
                          text=True).stdout.split()
    width, height = int(size[size.index("pixelWidth:") + 1]), int(size[size.index("pixelHeight:") + 1])
    crop_w, crop_h = (width, round(width * H / W)) if width * H <= height * W else (round(height * W / H), height)
    if crop_w < W * 3:
        sys.exit(f"{source.name} is {width}×{height}: at least {W * 3}×{H * 3} is needed for @3x")
    folder = OUT / f"home-{issue}.imageset"
    folder.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        cropped = Path(tmp) / "cropped.png"
        subprocess.run(["sips", "-c", str(crop_h), str(crop_w), str(source), "--out", str(cropped)], check=True, capture_output=True)
        for scale in (2, 3):
            subprocess.run(["sips", "-z", str(H * scale), str(W * scale), "-s", "format", "jpeg", "-s", "formatOptions", "85",
                            str(cropped), "--out", str(folder / f"home-{issue}@{scale}x.jpg")], check=True, capture_output=True)
    write_contents(folder, issue)
    print(folder.relative_to(ROOT))


def placeholders():
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "Contents.json").write_text(json.dumps({"info": {"author": "xcode", "version": 1},
                                                   "properties": {"provides-namespace": True}}, indent=2) + "\n")
    for issue, colours in ISSUES.items():
        folder = OUT / f"home-{issue}.imageset"
        folder.mkdir(exist_ok=True)
        images = []
        for scale in (2, 3):
            name = f"home-{issue}@{scale}x.jpg"
            png = folder / f"home-{issue}@{scale}x.png"
            render(svg(colours), scale, png)
            # Grain doesn't compress as PNG; a JPEG is a tenth of the size and looks the same.
            subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "85", str(png), "--out", str(folder / name)],
                           check=True, capture_output=True)
            png.unlink()
            images.append({"filename": name, "idiom": "universal", "scale": f"{scale}x"})
        (folder / "Contents.json").write_text(json.dumps({"images": images, "info": {"author": "xcode", "version": 1}},
                                                         indent=2) + "\n")
        print(folder.relative_to(ROOT))


if __name__ == "__main__":
    if sys.argv[1:2] == ["import"] and len(sys.argv) == 4:
        import_art(sys.argv[2], sys.argv[3])
    elif sys.argv[1:] == ["placeholder"]:
        placeholders()
    else:
        sys.exit(__doc__)
