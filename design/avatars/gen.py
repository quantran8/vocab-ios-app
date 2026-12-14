"""Avatars: the public name's first letter on one of 24 two-tone patterns (DESIGN_SYSTEM 4.8).
Run: python3 -I design/avatars/gen.py. Writes the SVGs and gallery here and the app's asset catalog; then run
android_app/tools/svg2vector/convert.py for Android. Never edit the output. The letter is live text in the apps,
never part of the SVG; its colour per pattern is in `AvatarPattern` (iOS) and `AvatarStyle` (Android)."""
import json
from pathlib import Path
OUT = Path(__file__).parent
W, D = '#FFFFFF', '#131217'
# The letter's area (44 x 34 and a circle of r 24 in the middle) is always one plain tone: no edge may cross it.
from math import cos, sin, pi
def at(r, a): return f'{48 + r * cos(a):.1f} {48 + r * sin(a):.1f}'
SUNBURST = '<circle cx="48" cy="48" r="30"/><path d="' + ''.join(f'M{at(29, (i-.3)*pi/6)}L{at(72, (i-.3)*pi/6)}L{at(72, (i+.3)*pi/6)}L{at(29, (i+.3)*pi/6)}Z' for i in range(12)) + '"/>'
SPARKLES = '<path d="' + ''.join(f'M{x} {y-11}C{x+1.5} {y-3} {x+3} {y-1.5} {x+11} {y}C{x+3} {y+1.5} {x+1.5} {y+3} {x} {y+11}C{x-1.5} {y+3} {x-3} {y+1.5} {x-11} {y}C{x-3} {y-1.5} {x-1.5} {y-3} {x} {y-11}Z' for x, y in ((21, 21), (75, 21), (21, 75), (75, 75))) + '"/>'
# name: base, second tone, letter colour, one simple shape in the second tone
P = {
 'arc': ('#3E68DB', '#3053C2', W, '<circle cx="96" cy="96" r="39"/>'),
 'half': ('#FFC81F', '#FFB800', D, '<path d="M96 42L42 96H96Z"/>'),
 'wave': ('#12673A', '#0E4A2A', W, '<path d="M0 78C16 68 30 86 48 80S80 68 96 78V96H0Z"/>'),
 'steps': ('#FF9883', '#FF7559', D, '<path d="M96 40H80V66H66V80H40V96H96Z"/>'),
 'ring': ('#222228', '#4A4A54', W, '<path d="M0 39A39 39 0 0 0 39 0H26A26 26 0 0 1 0 26ZM96 57A39 39 0 0 0 57 96H70A26 26 0 0 1 96 70Z"/>'),
 'leaf': ('#A0EABE', '#6BDC9A', D, '<path d="M14 14H50A32 32 0 0 1 82 46V82H46A32 32 0 0 1 14 50Z"/>'),
 'bands': ('#BACCF6', '#92AEEF', D, '<path d="M0 42L42 0H55L0 55ZM0 18L18 0H30L0 30ZM96 41V54L54 96H41ZM96 66V78L78 96H66Z"/>'),
 'lens': ('#8C2A1D', '#BA3421', W, '<path d="M0 0C20 29 76 29 96 0ZM0 96C20 67 76 67 96 96Z"/>'),
 'disc': ('#FFF4C5', '#FFE88A', D, '<circle cx="48" cy="48" r="36"/>'),
 'peak': ('#1A2A5B', '#28449E', W, '<path d="M-4 96L18 60L40 96ZM50 96L78 56L106 96Z"/>'),
 'scallop': ('#FFDFD8', '#FFBFB1', D, '<path d="M27 0A21 21 0 0 0 69 0ZM27 96A21 21 0 0 1 69 96ZM0 27A21 21 0 0 1 0 69ZM96 27A21 21 0 0 0 96 69Z"/>'),
 'columns': ('#E2E2E7', '#C8C8D0', D, '<path d="M8 0H19V96H8ZM77 0H88V96H77Z"/>'),
 # second set: two ramps per pattern, both light or both dark so the letter reads on either
 'sunrise': ('#FFBFB1', '#FFD84A', D, '<circle cx="48" cy="80" r="59"/>'),
 'hills': ('#BACCF6', '#6BDC9A', D, '<path d="M0 62C14 60 22 74 40 79S78 76 96 58V96H0Z"/>'),
 'weave': ('#22387D', '#12673A', W, '<path d="M0 0H66V21H0ZM75 0H96V66H75ZM30 75H96V96H30ZM0 30H21V96H0Z"/>'),
 'diamond': ('#FFE88A', '#FF9883', D, '<path d="M48 4L92 48L48 92L4 48Z"/>'),
 'orbit': ('#1A2A5B', '#BA3421', W, '<circle cx="48" cy="48" r="41"/><circle cx="48" cy="48" r="29" fill="#1A2A5B"/>'),
 'sash': ('#A0EABE', '#FFE88A', D, '<path d="M42 0H96V54ZM0 42L54 96H0Z"/>'),
 'sunburst': ('#FF9883', '#FFD84A', D, SUNBURST),
 'tide': ('#34343C', '#28449E', W, '<path d="M0 12C16 2 32 2 48 12S80 22 96 12V0H0ZM0 84C16 74 32 74 48 84S80 94 96 84V96H0Z"/>'),
 'arch': ('#DCE6FB', '#FFBFB1', D, '<path d="M14 96V48A34 34 0 0 1 82 48V96Z"/>'),
 'corners': ('#0E4A2A', '#875A06', W, '<path d="M96 0H57A39 39 0 0 0 96 39ZM0 96V57A39 39 0 0 1 39 96Z"/>'),
 'sparkles': ('#92AEEF', '#FFE88A', D, SPARKLES),
 'dunes': ('#8C2A1D', '#22387D', W, '<path d="M0 0H96V8C64 10 26 20 0 56Z"/>'),
}
ASSETS = OUT.parent.parent / 'Syll/Resources/Assets.xcassets/Avatars'
INFO = {'info': {'author': 'xcode', 'version': 1}}
def write_json(path, value): path.write_text(json.dumps(value, indent=2) + '\n')
ASSETS.mkdir(exist_ok=True)
write_json(ASSETS / 'Contents.json', INFO | {'properties': {'provides-namespace': True}})
for n, (bg, tone, _, art) in P.items():
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96" width="96" height="96"><rect width="96" height="96" fill="{bg}"/><g fill="{tone}">{art}</g></svg>\n'
    (OUT / f'{n}.svg').write_text(svg)
    folder = ASSETS / f'{n}.imageset'
    folder.mkdir(exist_ok=True)
    (folder / f'{n}.svg').write_text(svg)
    write_json(folder / 'Contents.json', {'images': [{'filename': f'{n}.svg', 'idiom': 'universal'}]} | INFO | {'properties': {'preserves-vector-representation': True}})

def av(n, l, s, cls=''): return f'<span class="a {cls}" style="--s:{s}px;color:{P[n][2]}"><img src="{n}.svg" alt=""><b>{l}</b></span>'
rows = [('swift_fox_8120', '1.240', 'sunrise'), ('curious_owl_0377', '985', 'orbit'), ('quan.tran', '910', 'arc'), ('sunny_panda_1234', '64', 'hills'), ('mai.le', '12', 'sparkles'), ('kind_seal_5510', '9', 'weave'), ('wendy.ng', '5', 'sunburst')]
board = ''.join(f'<div class="row{" me" if u == "quan.tran" else ""}"><i>{i}</i>{av(n, u[0].upper(), 40)}<span class="n">{u}</span><strong>{lp} LP</strong></div>' for i, (u, lp, n) in enumerate(rows, 1))
(OUT / 'index.html').write_text(f'''<!doctype html><html lang="vi"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Ảnh đại diện · chữ cái</title><style>
*{{box-sizing:border-box}}body{{margin:0;background:#fff;color:#131217;font:16px/1.5 -apple-system,system-ui,sans-serif}}main{{max-width:900px;margin:auto;padding:32px 24px}}
h1{{font-size:30px;letter-spacing:-.02em;margin:0}}h2{{font-size:18px;margin:32px 0 12px}}p{{color:#62626D;margin:4px 0 0}}
.a{{position:relative;width:var(--s);height:var(--s);border-radius:50%;overflow:hidden;flex:none;display:grid;place-items:center}}.sq{{border-radius:20px}}.a img{{position:absolute;inset:0;width:100%;height:100%}}.a b{{position:relative;font-size:calc(var(--s)*.46);font-weight:800;line-height:1}}
.big{{display:grid;grid-template-columns:repeat(auto-fill,minmax(112px,1fr));gap:24px}}.cols{{display:grid;grid-template-columns:repeat(auto-fit,minmax(320px,1fr));gap:0 32px}}
.card{{border:2px solid #E2E2E7;border-radius:20px;overflow:hidden}}.row{{display:flex;align-items:center;gap:12px;min-height:58px;padding:0 16px}}.row+.row{{border-top:1.5px solid #EFEFF2}}.me{{background:#EEF3FD}}.row i{{font:800 16px system-ui;width:16px;color:#A3A3AE}}.n{{flex:1;font-weight:600;min-width:0;overflow:hidden;text-overflow:ellipsis}}.row strong{{font-size:14px}}
.prof{{display:flex;align-items:center;gap:16px;font-size:20px}}.prof .n{{font-weight:800}}.prof u{{font-size:15px;font-weight:700;color:#3053C2;text-decoration:none}}
.grid{{display:grid;grid-template-columns:repeat(4,1fr);gap:12px;justify-items:center;margin-top:24px}}.grid>div{{padding:4px;border:3px solid transparent;border-radius:50%}}.grid>.on{{border-color:#3E68DB}}</style><main>
<h1>Ảnh đại diện: chữ cái trên nền hoạ tiết</h1><p>Chữ đầu của tên, người học chọn một trong 24 nền. Vùng sau chữ luôn là một màu trơn.</p>
<h2>24 nền</h2><div class="big">{''.join(av(n, 'QWMGRS'[i % 6], 112, 'sq') for i, n in enumerate(P))}</div>
<div class="cols"><div><h2>Hồ sơ 64pt và lưới chọn 56pt</h2><div class="prof">{av('arc', 'Q', 64, 'sq')}<span class="n">quan.tran</span><u>Sửa</u></div><div class="grid">{''.join(f'<div class="{"on" if n == "arc" else ""}">{av(n, "Q", 56)}</div>' for n in P)}</div></div>
<div><h2>Bảng xếp hạng 40pt</h2><div class="card">{board}</div></div></div></main></html>''')

def lum(h):
    v = [int(h[i:i+2], 16) / 255 for i in (1, 3, 5)]
    r, g, b = [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in v]
    return .2126 * r + .7152 * g + .0722 * b
for n, (a, b, c, _) in P.items():  # the letter must read on both tones
    for bg in (a, b):
        hi, lo = sorted((lum(bg), lum(c)), reverse=True)
        ratio = (hi + .05) / (lo + .05)
        assert ratio >= 4.5, (n, bg, round(ratio, 2))
