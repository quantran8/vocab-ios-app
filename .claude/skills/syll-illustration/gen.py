"""Generates Syll's illustration SVGs (DESIGN_SYSTEM §4.7, style F) into design/illustrations/.

This file is the single source of the art: the SVGs are its output, never edit them by hand.
Objects only (no Syllie, who is composed in the app). No <text>: letters are stroked paths. Light from the right.
Usage: python3 -I .claude/skills/syll-illustration/gen.py [out_dir]   (default: design/illustrations, and then the
SVGs are copied into Syll/Resources/Assets.xcassets/Illustrations; with out_dir nothing is shipped)
See SKILL.md next to this file for the workflow and the construction rules."""
import math, sys, os, re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'design', 'illustrations')
K = dict(
    w='#FFFFFF', i50='#F7F7F9', i100='#EFEFF2', i200='#E2E2E7', i300='#C8C8D0', i400='#A3A3AE', i500='#80808C', i700='#4C4C57', i800='#34343C', i950='#131217',
    b50='#EEF3FD', b100='#DCE6FB', b200='#BACCF6', b300='#92AEEF', b400='#6A8DE6', b500='#3E68DB', b600='#3053C2', b700='#28449E', b800='#22387D',
    g50='#EAFBF1', g100='#CFF5DE', g200='#A0EABE', g300='#6BDC9A', g400='#45D17E', g500='#2BC86A', g600='#1FA857', g700='#188646', g800='#12673A',
    c50='#FFF1EE', c100='#FFDFD8', c200='#FFBFB1', c300='#FF9883', c400='#FF7559', c500='#FF5A3C', c600='#E5432A', c700='#BA3421', c800='#8C2A1D',
    p50='#F4F0FF', p100='#E8DFFF', p200='#D2C0FF', p300='#B497FF', p400='#9670FA', p500='#7C4FF0', p600='#6838D6', p700='#5329AE', p800='#3F2085', p900='#2C175C',
    s50='#FFFBEA', s100='#FFF4C5', s200='#FFE88A', s300='#FFD84A', s400='#FFC81F', s500='#FFB800', s600='#E09A00', s700='#B47800',
)
f = lambda v: f'{v:.2f}'.rstrip('0').rstrip('.')

def svg(name, vb, body):
    with open(os.path.join(OUT, name + '.svg'), 'w') as fh:
        fh.write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}">\n{body}\n</svg>\n')

# ---------- letters as stroked paths, in a 10×10 box (x-height 3.6..9) ----------
GLYPH = {
    'a': '<circle cx="4.9" cy="6.3" r="2.6" fill="none"/><path d="M7.5 3.6V9"/>',
    'e': '<path d="M2.4 6.2H7.5A2.6 2.65 0 1 0 6.8 8.2"/>',
    'o': '<circle cx="5" cy="6.3" r="2.7" fill="none"/>',
    's': '<path d="M7 4.3Q6.4 3.6 5 3.6Q3.1 3.6 3.1 4.9Q3.1 5.9 5 6.2Q7.1 6.5 7.1 7.8Q7.1 9 5 9Q3.4 9 2.8 8.2"/>',
    'r': '<path d="M3.6 3.6V9M3.6 5.8Q4.1 3.6 7 3.6"/>',
    't': '<path d="M4.4 1.9V7.6Q4.4 9 6.1 9H6.9M2.6 3.7H6.7"/>',
    'n': '<path d="M3 9V3.6M3 5.6Q3.4 3.6 5.3 3.6Q7.3 3.6 7.3 5.6V9"/>',
    'i': '<path d="M5 3.8V9"/><circle cx="5" cy="1.9" r=".9" stroke="none"/>',
    'w': '<path d="M1.8 3.6L3.4 9L5 4.6L6.6 9L8.2 3.6"/>',
    '?': '<path d="M3.3 3.4Q3.5 1.4 5.3 1.4Q7.3 1.4 7.3 3.2Q7.3 4.6 5.3 5.4V6.8"/><circle cx="5.3" cy="8.8" r=".95" stroke="none"/>',
}
def glyph(ch, x, y, size, color, sw=1.5):
    """Glyph `ch` centred on (x, y) at `size` px for the 10-unit box."""
    k = size / 10
    body = GLYPH[ch].replace('stroke="none"', f'stroke="none" fill="{color}"')
    return (f'<g transform="translate({f(x - 5 * k)} {f(y - 5.6 * k)}) scale({f(k)})" stroke="{color}" fill="none" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{body}</g>')

# ---------- postage stamp: one closed outline with round holes bitten out of it ----------
def perforated(edges, counts, r, sweep=0):
    """Path along four edges (each a function 0..1 -> point, clockwise; sweep=1 when counter-clockwise) with `counts[i]`
    half-round holes of radius r. Every tooth is the same width and each corner is a whole tooth, never a hole."""
    d = ''
    for at, n in zip(edges, counts):
        L = sum(math.dist(at(i / 12), at((i + 1) / 12)) for i in range(12))
        tooth = (L - n * 2 * r) / (n + 1)
        x, y = at(0)
        d += f'{"L" if d else "M"}{f(x)} {f(y)}'
        for i in range(n):
            a = tooth + i * (tooth + 2 * r)
            (x0, y0), (x1, y1) = at(a / L), at((a + 2 * r) / L)
            d += f'L{f(x0)} {f(y0)}A{f(r)} {f(r)} 0 0 {sweep} {f(x1)} {f(y1)}'
    return d + 'Z'

# a sprig in a 56 x 66 stamp, centred on (28, 25.5): base x, y, length, angle from upright, half-width of each leaf
SPRIG = ((28, 21, 11, 0, 3.6), (28, 28, 11, -48, 3.4), (28, 28, 11, 48, 3.4), (28, 36, 12.5, -56, 3.6), (28, 36, 12.5, 56, 3.6))

def postage(x, y, w, h, rot, paper, panel, sprig, cols=4, rows=5):
    """Coloured paper (white would vanish on a white card), a dark panel, a one-colour sprig. No scenery: a sun over a
    hill read as childish clip art and as the "image" placeholder icon."""
    r = w * .0625
    line = lambda a, b: lambda q: (a[0] + (b[0] - a[0]) * q, a[1] + (b[1] - a[1]) * q)
    c = [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]
    d = perforated([line(c[i], c[(i + 1) % 4]) for i in range(4)], (cols, rows, cols, rows), r)
    m, k = w * .14, w / 56 * 1.22
    leaves = ''.join(f'<path transform="translate({a} {b}) rotate({t})" d="M0 0C{-g} {f(-l * .35)} {f(-g * .8)} {f(-l * .75)} 0 {-l}'
                     f'C{f(g * .8)} {f(-l * .75)} {g} {f(-l * .35)} 0 0Z"/>' for a, b, l, t, g in SPRIG)
    return (f'<g transform="rotate({rot} {f(x + w / 2)} {f(y + h / 2)})"><path d="{d}" fill="{paper}"/>'
            f'<rect x="{f(x + m)}" y="{f(y + m)}" width="{f(w - 2 * m)}" height="{f(h - 2 * m)}" fill="{panel}"/>'
            f'<g transform="translate({f(x + w / 2)} {f(y + h / 2)}) scale({f(k)}) translate(-28 -25.5)" fill="{sprig}">'
            f'<path d="M28 41V18" stroke="{sprig}" stroke-width="1.7" stroke-linecap="round"/>{leaves}</g></g>')

# ---------- letter cube: front, lit top, right side ----------
def cube(x, y, s, tones, ch=None, rot=0, ink=None, outline=None, id_=None):
    front, top, side, edge = tones
    d = s * .34
    g = [f'<path d="M{f(x)} {f(y)}L{f(x + d)} {f(y - d)}L{f(x + s + d)} {f(y - d)}L{f(x + s)} {f(y)}Z" fill="{top}"/>',
         f'<path d="M{f(x + s)} {f(y)}L{f(x + s + d)} {f(y - d)}L{f(x + s + d)} {f(y + s - d)}L{f(x + s)} {f(y + s)}Z" fill="{side}"/>',
         f'<rect x="{f(x)}" y="{f(y)}" width="{f(s)}" height="{f(s)}" fill="{front}"/>',
         # rounded-off edges: a lighter line where top meets front, a darker one where front meets side
         f'<path d="M{f(x + .8)} {f(y + .6)}H{f(x + s - .8)}" stroke="{top}" stroke-width="1.2" stroke-linecap="round"/>',
         f'<path d="M{f(x + s)} {f(y + .8)}V{f(y + s - .8)}" stroke="{edge}" stroke-width="1" stroke-linecap="round"/>']
    if outline:   # white cubes on a white page need the card outline (§4.7)
        g.append(f'<path d="M{f(x)} {f(y + s)}V{f(y)}L{f(x + d)} {f(y - d)}H{f(x + s + d)}V{f(y + s - d)}L{f(x + s)} {f(y + s)}Z" '
                 f'fill="none" stroke="{outline}" stroke-width="1.6" stroke-linejoin="round"/>')
    if ch:
        g.append(glyph(ch, x + s / 2, y + s / 2 + s * .06, s * .78, ink or K['i800'], sw=1.55))
    inner = ''.join(g)
    gid = f' id="{id_}"' if id_ else ''
    return f'<g{gid} transform="rotate({rot} {f(x + s / 2)} {f(y + s / 2)})">{inner}</g>' if rot else (f'<g{gid}>{inner}</g>' if id_ else inner)

SUN = (K['s300'], K['s200'], K['s500'], K['s600'])
WHITE = (K['w'], K['i100'], K['i200'], K['i300'])
CORAL = (K['c300'], K['c200'], K['c500'], K['c600'])
GREEN = (K['g300'], K['g200'], K['g500'], K['g600'])
BLUE = (K['b300'], K['b200'], K['b500'], K['b600'])

def spark(x, y, s, c=K['s400'], id_=None):
    return f'<path{f' id="{id_}"' if id_ else ''} transform="translate({f(x)} {f(y)}) scale({f(s)})" d="M0-10C.8-3.5 3.5-.8 10 0C3.5.8.8 3.5 0 10C-.8 3.5-3.5.8-10 0C-3.5-.8-.8-3.5 0-10Z" fill="{c}"/>'

# =====================================================================
# 1. JAR OF LETTERS (Sun glass, Blue knurled lid). Done / all learned.
# =====================================================================
def jar(spot=False):
    cx, top, bot, rx, ry = 70, 50, 150, 48, 10.5        # glass body
    out = []
    body = f'M{cx - rx} {top}V{bot}A{rx} {ry} 0 0 0 {cx + rx} {bot}V{top}Z'
    inner = f'M{cx - rx + 3} {top}V{bot}A{rx - 3} {ry - 2.5} 0 0 0 {cx + rx - 3} {bot}V{top}Z'
    out.append(f'<defs><clipPath id="jarIn"><path d="{inner}"/></clipPath></defs>')
    # back of the glass and its floor
    out.append(f'<path d="{body}" fill="{K["s50"]}"/>')
    out.append(f'<ellipse cx="{cx}" cy="{bot}" rx="{rx - 3}" ry="{ry - 2.5}" fill="{K["s100"]}"/>')
    # letter cubes, bottom layer first; each layer sits on the one below
    if spot:
        layers = [[(26, 124, SUN, None, -2), (60, 125, WHITE, None, 3), (92, 124, CORAL, None, -3)],
                  [(40, 94, CORAL, None, 3), (74, 95, GREEN, None, -4)],
                  [(56, 64, SUN, None, -5)]]
        s = 30
    else:
        layers = [[(26, 126, SUN, 'a', -2), (51, 128, WHITE, 'e', 3), (77, 126, CORAL, 's', -3)],
                  [(36, 103, WHITE, 'r', 4), (62, 104, GREEN, 'o', -3), (86, 104, SUN, 't', 5)],
                  [(46, 80, SUN, 'n', -5), (72, 82, WHITE, 'i', 3)],
                  [(58, 58, CORAL, 'w', -4)]]
        s = 22
    cubes = ''.join(cube(x, y, s, t, ch, r, id_=f'cube-{i}') for i, (x, y, t, ch, r) in enumerate(c for layer in layers for c in layer))
    out.append(f'<g clip-path="url(#jarIn)">{cubes}</g>')
    # glass: a light veil, the shadow side as a band that follows the curve, the rim light on the right
    out.append(f'<path d="{body}" fill="#FFFFFF" fill-opacity=".16"/>')
    bw = 20; u = (bw - rx) / rx; yy = ry * math.sqrt(1 - u * u)
    out.append(f'<path d="M{cx - rx} {top}A{rx} {ry} 0 0 0 {f(cx - rx + bw)} {f(top + yy)}V{f(bot + yy)}A{rx} {ry} 0 0 1 {cx - rx} {bot}Z" fill="{K["s400"]}" fill-opacity=".38"/>')
    out.append(f'<path d="M{cx + rx - 5} {top + 8}V{bot - 2}" stroke="#FFFFFF" stroke-width="2" stroke-opacity=".7" stroke-linecap="round"/>')
    # the glint (the one allowed): a long stroke and a dot
    gl = 9 if spot else 5
    out.append(f'<path d="M{cx + 31} {top + 16}Q{cx + 35} {top + 36} {cx + 34} {top + 56}" fill="none" stroke="#FFFFFF" stroke-width="{gl}" stroke-linecap="round"/>')
    out.append(f'<circle cx="{cx + 34}" cy="{top + 56 + gl * 2.2}" r="{gl * .5}" fill="#FFFFFF"/>')
    # glass outline and the thick base
    sw = 4.5 if spot else 2.6
    out.append(f'<path d="M{cx - rx + 2} {bot + 3}A{rx - 2} {ry - 1} 0 0 0 {cx + rx - 2} {bot + 3}" fill="none" stroke="{K["s500"]}" stroke-width="{sw}" stroke-opacity=".6"/>')
    # shoulder rim seen from above, and the neck
    out.append(f'<ellipse cx="{cx}" cy="{top}" rx="{rx}" ry="{ry}" fill="{K["s200"]}"/>')
    out.append(f'<ellipse cx="{cx}" cy="{top + 1}" rx="{rx - 7}" ry="{ry - 3}" fill="{K["s300"]}"/>')
    out.append(f'<path d="M{cx - rx} {bot}V{top}A{rx} {ry} 0 0 1 {cx + rx} {top}V{bot}A{rx} {ry} 0 0 1 {cx - rx} {bot}Z" fill="none" stroke="{K["s400"]}" stroke-width="{sw}" stroke-linejoin="round"/>')
    nr = 38
    out.append(f'<path d="M{cx - nr} {top - 12}V{top}A{nr} 7.5 0 0 0 {cx + nr} {top}V{top - 12}Z" fill="{K["s200"]}"/>')
    u = (12 - nr) / nr
    out.append(f'<path d="M{cx - nr} {top - 12}V{top}A{nr} 7.5 0 0 0 {f(cx - nr + 12)} {f(top + 7.5 * math.sqrt(1 - u * u))}V{top - 12}Z" fill="{K["s400"]}" fill-opacity=".5"/>')
    # lid: side with knurls that follow the curve, dark shadow side, rolled bottom edge, lit top
    lt, lh, lr, lry = top - 30, 17, 42, 8.5
    lid_at = len(out)
    out.append(f'<path d="M{cx - lr} {lt}V{lt + lh}A{lr} {lry} 0 0 0 {cx + lr} {lt + lh}V{lt}Z" fill="{K["b500"]}"/>')
    knurls = []
    n = 9 if spot else 17
    for i in range(1, n):
        u = -1 + 2 * i / n
        x = cx + lr * u
        yy = lry * math.sqrt(max(0, 1 - u * u))
        c = K['b700'] if u < -.45 else K['b600']
        knurls.append(f'<path d="M{f(x)} {f(lt + yy + 2.5)}V{f(lt + lh + yy - 2.5)}" stroke="{c}" stroke-width="{3.4 if spot else 2}" stroke-linecap="round"/>')
    out.append(''.join(knurls))
    u = (15 - lr) / lr; yy = lry * math.sqrt(1 - u * u)
    out.append(f'<path d="M{cx - lr} {lt}V{lt + lh}A{lr} {lry} 0 0 0 {f(cx - lr + 15)} {f(lt + lh + yy)}V{f(lt + yy)}A{lr} {lry} 0 0 1 {cx - lr} {lt}Z" fill="{K["b700"]}" fill-opacity=".75"/>')
    rb = 4 if spot else 3
    out.append(f'<path d="M{cx - lr} {lt + lh - rb}A{lr} {lry} 0 0 0 {cx + lr} {lt + lh - rb}V{lt + lh}A{lr} {lry} 0 0 1 {cx - lr} {lt + lh}Z" fill="{K["b700"]}"/>')
    out.append(f'<ellipse cx="{cx}" cy="{lt}" rx="{lr}" ry="{lry}" fill="{K["b300"]}"/>')
    out.append(f'<ellipse cx="{cx}" cy="{lt + .8}" rx="{lr - 9}" ry="{lry - 2.6}" fill="{K["b400"]}"/>')
    out.append(f'<path d="M{cx + 14} {lt - lry + 2.4}A{lr - 3} {lry - 1.2} 0 0 1 {cx + lr - 4} {lt - 1}" fill="none" stroke="{K["b200"]}" stroke-width="{3 if spot else 2}" stroke-linecap="round"/>')
    out[lid_at:] = ['<g id="lid">' + ''.join(out[lid_at:]) + '</g>']
    return '\n'.join(out)

# C1 "all learned": the full jar with two Sun sparks, the shared accent for joy (§4.7)
svg('jar', '0 0 138 166', jar() + spark(124, 22, .8, id_='spark-0') + spark(10, 62, .5, K['s300'], id_='spark-1'))
svg('jar-spot', '14 4 112 162', jar(spot=True))

# =====================================================================
# 2. CARDBOARD BOX (Blue), flaps folded down against the outside.
#    box: empty (E1). box-card-spot: a new word card pops out (S2).
# =====================================================================
def box(card=False, spot=False):
    # front face, depth going up-right
    x0, y0, w, h = 14, 62, 92, 74
    dx, dy = 36, -22
    fl = 22                                      # flap length folded down
    t = 3.4                                      # cardboard thickness seen on the rim
    out = []
    P = lambda *pts: 'M' + 'L'.join(f'{f(a)} {f(b)}' for a, b in pts) + 'Z'
    add = lambda p, q, k=1: (p[0] + q[0] * k, p[1] + q[1] * k)
    L = math.hypot(dx, dy); e = (dx / L, dy / L)  # unit depth direction
    A, B, C, D = (x0, y0), (x0 + w, y0), (x0 + w + dx, y0 + dy), (x0 + dx, y0 + dy)
    # inner edge of the rim: each wall's thickness measured along its own normal (x for side walls, depth for front/back)
    A2 = add(add(A, (t, 0)), e, t); B2 = add(add(B, (-t, 0)), e, t)
    C2 = add(add(C, (-t, 0)), e, -t); D2 = add(add(D, (t, 0)), e, -t)
    opening = P(A2, B2, C2, D2)
    out.append(f'<defs><clipPath id="open"><path d="{opening}"/></clipPath></defs>')
    # inside: floor darkest, back wall mid, left wall lit (it faces the light)
    hh = h * .55
    out.append(f'<g clip-path="url(#open)"><path d="{opening}" fill="{K["b800"]}"/>'
               f'<path d="{P(D2, C2, (C2[0], C2[1] + hh), (D2[0], D2[1] + hh))}" fill="{K["b700"]}"/>'
               f'<path d="{P(A2, D2, (D2[0], D2[1] + hh), (A2[0], A2[1] + hh))}" fill="{K["b600"]}"/></g>')
    # the rim: four trapezoids sharing mitred corners, so the band is one even width all round.
    # Back and left rims sit behind anything standing in the box; front and right rims in front of it.
    rim = dict(front=P(A, B, B2, A2), right=P(B, C, C2, B2), back=P(C, D, D2, C2), left=P(D, A, A2, D2))
    out.append(f'<path d="{rim["back"]}" fill="{K["b200"]}"/><path d="{rim["left"]}" fill="{K["b300"]}"/>')
    if card:
        cxx, cyy, cw, ch_ = 46, 6, 40, 52
        out.append(f'<defs><clipPath id="inBox"><path d="M-20 -40H220V{f(A2[1])}H-20Z"/></clipPath></defs>')
        out.append(f'<g id="card" clip-path="url(#inBox)"><g transform="rotate(10 {cxx + cw / 2} {cyy + ch_ / 2})">'
                   f'<rect x="{cxx - 2.4}" y="{cyy + 3}" width="{cw}" height="{ch_}" rx="6" fill="{K["i200"]}"/>'
                   f'<rect x="{cxx}" y="{cyy}" width="{cw}" height="{ch_}" rx="6" fill="#FFFFFF" stroke="{K["i200"]}" stroke-width="2"/>'
                   f'<rect x="{cxx + 7}" y="{cyy + 10}" width="22" height="{6 if spot else 5}" rx="{3 if spot else 2.5}" fill="{K["b500"]}"/>'
                   f'<rect x="{cxx + 7}" y="{cyy + 21}" width="14" height="{5 if spot else 4}" rx="2" fill="{K["b200"]}"/></g></g>')
    # front face, with the darker strip where it meets the ground
    E, F = (x0 + w, y0 + h), (x0 + w + dx, y0 + h + dy)
    out.append(f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" fill="{K["b400"]}"/>')
    out.append(f'<rect x="{x0}" y="{y0 + h - 4}" width="{w}" height="4" fill="{K["b500"]}"/>')
    # right side face (lit), same 4pt ground strip
    out.append(f'<path d="{P(B, C, F, E)}" fill="{K["b300"]}"/>')
    out.append(f'<path d="{P((E[0], E[1] - 4), (F[0], F[1] - 4), F, E)}" fill="{K["b400"]}"/>')
    # folded flaps: the shadow each casts under its edge is one 3pt band, continuous round the corner
    sb = 3
    out.append(f'<path d="{P((x0, y0 + fl), (B[0], B[1] + fl), (B[0], B[1] + fl + sb), (x0, y0 + fl + sb))}" fill="{K["b500"]}"/>')
    out.append(f'<path d="{P((B[0], B[1] + fl), (C[0], C[1] + fl), (C[0], C[1] + fl + sb), (B[0], B[1] + fl + sb))}" fill="{K["b400"]}"/>')
    out.append(f'<rect x="{x0}" y="{y0}" width="{w}" height="{fl}" fill="{K["b300"]}"/>')
    out.append(f'<path d="{P(B, C, (C[0], C[1] + fl), (B[0], B[1] + fl))}" fill="{K["b200"]}"/>')
    if not spot:
        # corrugated edge where the front flap was cut
        wave = ''.join('q1.5 -1.6 3 0q1.5 1.6 3 0' for _ in range(int(w / 6)))
        out.append(f'<path d="M{x0} {y0 + fl}{wave}" fill="none" stroke="{K["b500"]}" stroke-width="1.3"/>')
    out.append(f'<path d="{rim["front"]}" fill="{K["b100"]}"/><path d="{rim["right"]}" fill="{K["b100"]}"/>')
    # packing tape from the rim down over the flap, torn end on the front face
    tx, tw, tl = x0 + 36, 15, 44
    zig = ''.join(f'L{f(tx + tw - (i + 1) * tw / 5)} {f(y0 + tl - (2.4 if i % 2 == 0 else 0))}' for i in range(5))
    out.append(f'<path d="M{tx} {y0}H{tx + tw}V{y0 + tl}{zig}Z" fill="{K["b100"]}" fill-opacity=".92"/>')
    out.append(f'<path d="M{tx} {y0 + 1}V{y0 + tl - 1}M{tx + tw} {y0 + 1}V{y0 + tl}" stroke="{K["b300"]}" stroke-width="1.2"/>')
    out.append(f'<path d="M{tx + 4} {y0 + 4}V{y0 + tl - 6}" stroke="#FFFFFF" stroke-width="1.6" stroke-opacity=".8" stroke-linecap="round"/>')
    # shipping label with a barcode
    lx, ly, lw, lh = x0 + 8, y0 + 34, 30, 26
    out.append(f'<rect x="{lx - 1.6}" y="{ly + 1.6}" width="{lw}" height="{lh}" rx="3" fill="{K["b500"]}"/>')
    out.append(f'<rect x="{lx}" y="{ly}" width="{lw}" height="{lh}" rx="3" fill="#FFFFFF"/>')
    if spot:
        out.append(f'<rect x="{lx + 5}" y="{ly + 6}" width="18" height="5" rx="2.5" fill="{K["i800"]}"/><rect x="{lx + 5}" y="{ly + 15}" width="11" height="4" rx="2" fill="{K["i300"]}"/>')
    else:
        out.append(f'<rect x="{lx + 4}" y="{ly + 4.5}" width="14" height="3.5" rx="1.75" fill="{K["i800"]}"/><rect x="{lx + 4}" y="{ly + 10.5}" width="9" height="3" rx="1.5" fill="{K["i300"]}"/>')
        bx = lx + 4
        for bw in [1.4, .7, 1.2, .7, 1.8, .7, 1, 1.4, .7, 1.2]:
            out.append(f'<rect x="{f(bx)}" y="{ly + 16}" width="{bw}" height="6.5" fill="{K["i800"]}"/>')
            bx += bw + .9
        # "this side up" arrows printed on the front
        for k in (0, 7):
            ax, ay = x0 + w - 22 + k, y0 + h - 22
            out.append(f'<path d="M{ax} {ay + 10}V{ay + 1}M{ax - 3} {ay + 4}L{ax} {ay + 1}L{ax + 3} {ay + 4}" fill="none" stroke="{K["b600"]}" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>')
        out.append(f'<path d="M{x0 + w - 26} {y0 + h - 9}H{x0 + w - 12}" stroke="{K["b600"]}" stroke-width="1.8" stroke-linecap="round"/>')
    if card:
        out.append(spark(x0 + w + 28, 14, .85, id_='spark-0'))
        out.append(spark(x0 + 14, 22, .55, K['s300'], id_='spark-1'))
    return '\n'.join(out)

svg('box', '4 30 156 112', box())
svg('box-card-spot', '4 -2 156 144', box(card=True, spot=True))

# =====================================================================
# 3. MICROPHONE (upright desk mic after the reference photo): a tall rounded slab turned so its left and top
#     faces show, fabric grille on the upper half, glossy lower half with the dial; the dial's bezel ring carries the
#     ramp (Green on, Coral off). Flat U yoke on coaxial washer + knob pivots, straight stem, round base.
#     Wireless, so no cable: muted = Coral ring with the push button pressed in. Spot: the whole mic, fewer details.
# =====================================================================
MIC = dict(coral=dict(lt=K['c200'], head=K['c300'], mid=K['c400'], shade=K['c500'], deep=K['c600'], dark=K['c700']),
           green=dict(lt=K['g200'], head=K['g300'], mid=K['g400'], shade=K['g500'], deep=K['g600'], dark=K['g700']))
def mic7(tone, muted=False, spot=False):
    T = MIC[tone]
    sw = 1.6 if spot else 1
    fx, fy, w, h = 74, 18, 38, 96                # front face. The Spot keeps the whole mic (body alone reads as a phone)
    rt, rb = w * .32, w * .34                    # rounded-square top and bottom, as in the reference
    dx, dy = -5, -2.5                            # back face offset: a thin left and top face show
    seam = fy + 50
    cx = fx + w / 2
    sid = f'{tone}{int(spot)}{int(muted)}'
    def rr(x, y):
        return (f'M{f(x + rt)} {f(y)}H{f(x + w - rt)}A{f(rt)} {f(rt)} 0 0 1 {f(x + w)} {f(y + rt)}V{f(y + h - rb)}'
                f'A{f(rb)} {f(rb)} 0 0 1 {f(x + w - rb)} {f(y + h)}H{f(x + rb)}A{f(rb)} {f(rb)} 0 0 1 {f(x)} {f(y + h - rb)}'
                f'V{f(y + rt)}A{f(rt)} {f(rt)} 0 0 1 {f(x + rt)} {f(y)}Z')
    # tangent points where the extrusion's silhouette leaves the corners (normal ⟂ offset)
    L = math.hypot(dx, dy); nx, ny = -dy / L, dx / L           # up-right: top-right corner
    tr = (fx + w - rt + rt * nx, fy + rt + rt * ny)
    bl = (fx + rb - rb * nx, fy + h - rb - rb * ny)
    hull = (rr(fx + dx, fy + dy) +
            f'M{f(tr[0])} {f(tr[1])}L{f(bl[0])} {f(bl[1])}L{f(bl[0] + dx)} {f(bl[1] + dy)}L{f(tr[0] + dx)} {f(tr[1] + dy)}Z')
    def cyl(xi, xo, r, side, top, face=None, ribs=0):
        # a short cylinder on the pivot axis from xi (inner) to xo (outer); its ends are ellipses (the axis turns
        # toward the viewer). face: colours of the outer end when it faces the viewer (left side), else plain silhouette
        e = r * .45
        lo, hi = min(xi, xo), max(xi, xo)
        g = (f'<ellipse cx="{f(xi)}" cy="{my}" rx="{f(e)}" ry="{f(r)}" fill="{side}"/>'
             f'<rect x="{f(lo)}" y="{f(my - r)}" width="{f(hi - lo)}" height="{f(2 * r)}" fill="{side}"/>'
             f'<ellipse cx="{f(xo)}" cy="{my}" rx="{f(e)}" ry="{f(r)}" fill="{side}"/>'
             f'<path d="M{f(lo + .6)} {f(my - r + 1)}H{f(hi - .6)}" stroke="{top}" stroke-width="1.2" stroke-linecap="round"/>')
        for i in range(ribs):
            x = lo + (hi - lo) * (i + .5) / ribs
            g += f'<path d="M{f(x)} {f(my - r + 2.4)}V{f(my + r - 1.2)}" stroke="{K["i950"]}" stroke-width=".8" stroke-linecap="round"/>'
        if face:
            g += (f'<ellipse cx="{f(xo)}" cy="{my}" rx="{f(e)}" ry="{f(r)}" fill="{face[0]}"/>'
                  f'<ellipse cx="{f(xo - e * .1)}" cy="{my}" rx="{f(e * .45)}" ry="{f(r * .45)}" fill="{face[1]}"/>')
        return g
    out = []
    my = 62                                      # yoke pivot height
    ax0, ax1 = fx + dx / 2 - 4.6, fx + w + dx / 2 + 5   # yoke arms at mid-depth
    ub = fy + h + 12 + dy / 2
    by, brx, bry, bth = 172, 36, 8, 6
    sx = (ax0 + ax1) / 2
    v = math.sqrt(1 - (20 / brx) ** 2)
    out.append(f'<path d="M{f(sx - brx)} {by}V{by + bth}A{brx} {bry} 0 0 0 {f(sx + brx)} {by + bth}V{by}Z" fill="{K["i800"]}"/>')
    out.append(f'<path d="M{f(sx - brx)} {by}V{by + bth}A{brx} {bry} 0 0 0 {f(sx - brx + 16)} {f(by + bth + bry * v)}V{f(by + bry * v)}A{brx} {bry} 0 0 1 {f(sx - brx)} {by}Z" fill="{K["i950"]}"/>')
    out.append(f'<ellipse cx="{f(sx)}" cy="{by}" rx="{brx}" ry="{bry}" fill="{K["i700"]}"/>')
    out.append(f'<path d="M{f(sx + 8)} {f(by - bry + 1.6)}A{brx - 3} {bry - 1.6} 0 0 1 {f(sx + brx - 5)} {by - 1.5}" fill="none" stroke="{K["i500"]}" stroke-width="1.8" stroke-linecap="round"/>')
    st, pw = ub, 4.2
    out.append(f'<rect x="{f(sx - pw)}" y="{f(st)}" width="{pw * 2}" height="{f(by - st)}" fill="{K["i700"]}"/><rect x="{f(sx - pw)}" y="{f(st)}" width="3.4" height="{f(by - st)}" fill="{K["i800"]}"/>')
    out.append(f'<rect x="{f(sx + 1.2)}" y="{f(st + 7)}" width="1.6" height="{f(by - st - 12)}" rx=".8" fill="{K["i500"]}"/>')
    out.append(f'<ellipse cx="{f(sx)}" cy="{by}" rx="{pw + 1.5}" ry="1.8" fill="{K["i800"]}"/>')
    # U yoke round the body, and the far knob that the body half hides
    ry_ = 15
    # the yoke is a flat strap: its width runs along the depth, so the front shows a thin edge, the left arm its
    # wide outer face (dark) and the bottom its top face
    def u(ox_, oy_, x0=ax0, x1=ax1, part='all'):
        a0, a1, b_ = x0 + ox_, x1 + ox_, ub + oy_
        m0, m1 = my + oy_, my + oy_   # the arms end at the pivot axis, under the knobs
        if part == 'left':
            return f'M{f(a0)} {f(m0)}V{f(b_ - ry_)}'
        return (f'M{f(a0)} {f(m0)}V{f(b_ - ry_)}Q{f(a0)} {f(b_)} {f(a0 + ry_)} {f(b_)}H{f(a1 - ry_)}'
                f'Q{f(a1)} {f(b_)} {f(a1)} {f(b_ - ry_)}V{f(m1)}')
    sd, n = 4, 10                          # strap width along the depth
    L2 = math.hypot(dx, dy); ux, uy = dx / L2, dy / L2
    steps = [(-sd / 2 + sd * i / n) for i in range(n + 1)]  # back edge (up-left, along dx/dy) first, front edge last
    st_ = 'fill="none" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"'
    out.append(cyl(ax1 + 1.2, ax1 + 3.6, 5.2, K["i800"], K["i700"], ribs=0 if spot else 2))   # far knob, behind its arm
    out.append(''.join(f'<path d="{u(-ux * k, -uy * k)}" stroke="{K["i800"]}" {st_}/>' for k in steps))
    out.append(''.join(f'<path d="{u(-ux * k, -uy * k, part="left")}" stroke="{K["i950"]}" {st_}/>' for k in steps[:-1]))
    out.append(f'<path d="{u(-ux * steps[-1], -uy * steps[-1])}" stroke="{K["i700"]}" {st_}/>')
    # far pivot (right): body → washer → arm → knob, nearest last; the outer ends turn away
    out.append(cyl(ax1 - 1.2, ax1 + 1.2, 4.2, K["i800"], K["i700"]))       # the arm's round end on the axis
    out.append(cyl(fx + w + dx / 2, ax1 - 1.2, 3.2, K["i950"], K["i800"]))   # washer, smaller than the knob
    # ---- body ----
    gc = f'm7g{sid}'
    top = f'M-20 {f(seam + (-20 - fx) * .5)}L200 {f(seam + (200 - fx) * .5)}V-20H-20Z'   # above the seam, slanted along the depth
    out.append(f'<defs><clipPath id="{gc}"><path d="{top}"/></clipPath><clipPath id="{gc}f"><path d="{rr(fx, fy)}"/></clipPath></defs>')
    out.append(f'<path d="{hull}" fill="{K["i950"]}"/>')
    # a thin plastic band runs round the sides at half the depth; the front face hides its far part
    out.append(f'<path d="{rr(fx + dx / 2, fy + dy / 2)}" fill="none" stroke="{K["i700"]}" stroke-width="{1.2 if spot else .9}"/>')
    # front face: each half lit by a crescent on the right and shaded by one on the left, both following the corners
    def part(cid, clip, dark, base, light, dl, dr):
        return (f'<defs><clipPath id="{cid}"><path d="{rr(fx + dl, fy)}"/></clipPath></defs>'
                f'<g clip-path="url(#{clip})"><path d="{rr(fx, fy)}" fill="{dark}"/>'
                f'<path d="{rr(fx + dl, fy)}" fill="{light}"/>'
                f'<g clip-path="url(#{cid})"><path d="{rr(fx - dr, fy - .6)}" fill="{base}"/></g></g>')
    out.append(f'<defs><clipPath id="{gc}t"><path d="M0 0H200V{seam}H0Z"/></clipPath>'
               f'<clipPath id="{gc}b"><path d="M0 {seam}H200V200H0Z"/></clipPath></defs>')
    out.append(f'<g clip-path="url(#{gc}f)">'
               + part(f'{gc}tc', f'{gc}t', K['i800'], K['i700'], K['i500'], 4, 6)
               + part(f'{gc}bc', f'{gc}b', K['i950'], K['i800'], K['i700'], 3.5, 4)
               # the plastic band round the sides frames the grille on the front; below, the body is the same plastic
               + f'<path d="M{fx} {seam}H{fx + w}" stroke="{K["i950"]}" stroke-width="{1.2 * sw}"/>'
               + '</g>')
    gl, ccx, ccy = rb - 2.2, fx + w - rb, fy + h - rb   # the one glint: a short arc on the glossy bottom-right corner
    p0 = (ccx + gl * math.cos(math.radians(12)), ccy + gl * math.sin(math.radians(12)))
    p1 = (ccx + gl * math.cos(math.radians(52)), ccy + gl * math.sin(math.radians(52)))
    out.append(f'<path d="M{f(p0[0])} {f(p0[1])}A{f(gl)} {f(gl)} 0 0 1 {f(p1[0])} {f(p1[1])}" '
               f'fill="none" stroke="{K["i500"]}" stroke-width="{1.4 * sw}" stroke-linecap="round"/>')
    kcy = seam + 29
    # dial: ramp bezel ring (lit on the right, shaded on the left), a dark gap, the knob standing out down-right
    rx_o, ry_o = (12.5, 13.5) if spot else (11.5, 12.5)   # the Spot: a thicker ring, its one colour
    rw = 3.6 if spot else 2.6
    rc = f'm7r{sid}'
    out.append(f'<defs><clipPath id="{rc}"><ellipse cx="{f(cx)}" cy="{kcy}" rx="{rx_o}" ry="{ry_o}"/></clipPath></defs>'
               f'<g clip-path="url(#{rc})"><rect x="{f(cx - rx_o)}" y="{f(kcy - ry_o)}" width="{rx_o * 2}" height="{ry_o * 2}" fill="{T["mid"]}"/>'
               f'<ellipse cx="{f(cx - 3)}" cy="{kcy + 2}" rx="{rx_o}" ry="{ry_o}" fill="{T["deep"]}"/>'
               f'<ellipse cx="{f(cx + 1.2)}" cy="{kcy - 1}" rx="{rx_o}" ry="{ry_o}" fill="{T["mid"]}"/></g>')
    kx_, ky_ = rx_o - rw, ry_o - rw
    out.append(f'<path d="M{f(cx + rx_o * .55)} {f(kcy - ry_o * .83 + .9)}A{rx_o - 1} {ry_o - 1} 0 0 1 {f(cx + rx_o - 1)} {f(kcy + 2)}" fill="none" stroke="{T["lt"]}" stroke-width="{1.3 * sw}" stroke-linecap="round"/>')
    out.append(f'<ellipse cx="{f(cx)}" cy="{kcy}" rx="{f(kx_)}" ry="{f(ky_)}" fill="{K["i950"]}"/>')
    # the dial is a push button (tap to mute), so no pointer; muted, it sits pressed in, almost flush with the face
    kr, kry = kx_ - 1.6, ky_ - 1.6
    lift = .25 if muted else 1                   # how far the cap stands out, down-right
    kx2, ky2 = cx + 1.8 * lift, kcy + .9 * lift
    out.append(f'<ellipse cx="{f(cx + .6 * lift)}" cy="{f(kcy + .3 * lift)}" rx="{f(kr)}" ry="{f(kry)}" fill="{K["i950"]}"/>'
               f'<ellipse cx="{f(kx2)}" cy="{f(ky2)}" rx="{f(kr)}" ry="{f(kry)}" fill="{K["i700"]}"/>'
               f'<path d="M{f(kx2 + kr * .2)} {f(ky2 - kry * .98 + 1.2)}A{f(kr - 1.2)} {f(kry - 1.2)} 0 0 1 {f(kx2 + kr - 1.2)} {f(ky2)}" fill="none" stroke="{K["i400"]}" stroke-width="{1.3 * sw}" stroke-linecap="round"/>')
    # near pivot (left): washer on the side face, the arm over it, the small knob outermost with its face showing
    out.append(cyl(fx + dx / 2, ax0 + 1.2, 3.2, K["i950"], K["i800"]))
    out.append(''.join(f'<path d="{u(-ux * k, -uy * k, part="left")}" stroke="{K["i950"]}" {st_}/>' for k in steps[:-1]))
    out.append(f'<path d="{u(-ux * steps[-1], -uy * steps[-1], part="left")}" stroke="{K["i700"]}" {st_}/>')
    out.append(cyl(ax0 + 1.2, ax0 - 1.2, 4.2, K["i800"], K["i700"], face=(K["i700"], K["i800"])))   # the arm's round end
    out.append(cyl(ax0 - 1.2, ax0 - 3.8, 5.2, K["i800"], K["i700"], face=(K["i700"], K["i800"]), ribs=0 if spot else 2))
    return '\n'.join(out)

svg('mic-off', '20 4 150 186', mic7('coral', muted=True))
svg('mic-spot', '40 6 100 182', mic7('green', spot=True))

# =====================================================================
# 4. PAPER PLANE (Coral), X1 every full-screen error: folded from a ruled notebook page, it has nosedived; the
#    ground is never drawn (§4.7), so the crash reads from the dive and the dust cloud the nose has gone into.
#    A dotted flight trail wobbles through a loop and breaks off before the tail.
# =====================================================================
def plane():
    ang, nx, ny = 38, 140, 132                   # dive angle (clockwise from flying right), where the nose ends
    ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    P = lambda x, y: (nx + x * ca - y * sa, ny + x * sa + y * ca)   # local frame: nose at (0,0) pointing +x
    pt = lambda *xy: ' '.join(f'{f(P(*q)[0])} {f(P(*q)[1])}' for q in xy)
    out = []
    # dotted trail: from the top left, one wobble loop, then it breaks off well before the tail
    out.append(f'<path d="M6 34C24 14 56 14 56 38C56 58 32 58 34 42C36 28 54 36 60 66" fill="none" stroke="{K["i300"]}" '
               f'stroke-width="3" stroke-dasharray=".1 7" stroke-linecap="round"/>')
    Nb = (0, 0)                                  # nose tip
    A = (-104, -40)                              # near wing tip (top)
    C = (-80, 2)                                 # tail end of the centre fold
    B = (-96, 24)                                # keel's lower tail corner
    F = (-74, 12)                                # inner corner of the tail fold
    out.append(f'<path d="M{pt(Nb, C, B)}Z" fill="{K["c500"]}"/>')                       # keel, under the wing
    out.append(f'<path d="M{pt(C, F, B)}Z" fill="{K["c700"]}"/>')                        # tail fold, in shadow
    out.append(f'<path d="M{pt(Nb, (-60, 12), B)}Z" fill="{K["c600"]}"/>')               # keel's far half
    wing = f'M{pt(Nb, A, C)}Z'
    out.append(f'<path d="{wing}" fill="{K["c300"]}"/>')                                  # near wing, lit
    out.append(f'<defs><clipPath id="plw"><path d="{wing}"/></clipPath></defs><g clip-path="url(#plw)" stroke="{K["c200"]}" stroke-width="1.5">'
               + ''.join(f'<path d="M{pt((-130, -50 + k), (10, 4 + k))}"/>' for k in (10, 18, 26)) + '</g>')   # ruled page lines, parallel to the leading edge
    out.append(f'<path d="M{pt((-26, -6), A, (-98, -30))}Z" fill="{K["c400"]}"/>')    # the wing's folded-down edge
    out.append(f'<path d="M{pt(Nb, C)}" stroke="{K["c200"]}" stroke-width="1.8" stroke-linecap="round"/>')   # centre crease
    # the nose has gone in: one dust cloud round the tip (bumpy top, flat bottom where the ground would be), lit at
    # the top right, with a few grains kicked up. Mid greys (Ink 300/400): near-white reads as a cloud. Lumps of one colour
    # merge into one cloud; separate lit circles read as balls.
    tipx, tipy = P(0, 0)
    base = tipy + 9                              # the cloud's flat bottom
    lumps = [(-24, 4.5), (-14, 7), (-3, 9.5), (9, 8.5), (19, 6.5), (28, 4.5)]
    sil = ''.join(f'<circle cx="{f(tipx + x)}" cy="{f(base - r * .55)}" r="{r}"/>' for x, r in lumps)
    out.append(f'<defs><clipPath id="plnd"><path d="M0 0H200V{f(base)}H0Z"/></clipPath><clipPath id="plns">{sil}</clipPath></defs>'
               f'<g clip-path="url(#plnd)"><g fill="{K["i300"]}">{sil}</g>'
               f'<g fill="{K["i200"]}">' + ''.join(f'<circle cx="{f(tipx + x + 2.2)}" cy="{f(base - r * .55 - 2.2)}" r="{f(r * .78)}"/>' for x, r in lumps[2:5]) + '</g>'
               f'<path d="M0 {f(base - 1.8)}H200V{f(base)}H0Z" fill="{K["i400"]}" clip-path="url(#plns)"/></g>')
    out.append(''.join(f'<circle cx="{f(tipx + x)}" cy="{f(tipy + y)}" r="{r}" fill="{K["i300"]}"/>'
                       for x, y, r in ((-30, -10, 1.6), (-20, -16, 1.2), (24, -12, 1.5), (33, -6, 1.1), (6, -20, 1.2))))
    return '\n'.join(out)

svg('plane', '0 0 180 170', plane())

# =====================================================================
# 5. RING OF STUDY CARDS (Green). S1 review (Spot, cards fanned out as if being flipped through),
#    E2 nothing to practise (Scene, cards stacked neatly, nothing to flip). A metal binder ring runs through a punched
#    hole in each card's top-left corner; the cards turn about it. Back half of the ring before the cards, front half after.
#    Each card shows its thickness on the left (the darker side). White faces, Green card-stock edges and header rule; a letter on the front.
# =====================================================================
def ringcards(neat=False, spot=False):
    W, H, r_ = 104, 70, 9
    hx, hy = 40, 52                              # the punched hole, the same for every card: the ring runs through it
    ho = 15                                      # hole's inset from the card's top-left corner
    # every card turns about the ring, so the bunch fans out round it; neat, they lie square as one block
    rots = [0, 0, 0] if neat else [34, 17, 0]
    # every card has a white face like a real study card (§4.7); the Green is its card-stock edge and header rule
    sw = 1.6 if spot else 1
    ra, rb, rr_ = 11, 17, -24                    # ring half-axes and tilt
    t0 = math.radians(35)                        # the hole sits at this point of the ring
    cr, sr = math.cos(math.radians(rr_)), math.sin(math.radians(rr_))
    ex, ey = ra * math.cos(t0), rb * math.sin(t0)
    rcx, rcy = hx - (ex * cr - ey * sr), hy - (ex * sr + ey * cr)
    ringw = 6.5 if spot else 4.6
    out = [f'<ellipse cx="{f(rcx)}" cy="{f(rcy)}" rx="{ra}" ry="{rb}" transform="rotate({rr_} {f(rcx)} {f(rcy)})" '
           f'fill="none" stroke="{K["i500"]}" stroke-width="{ringw}"/>']
    x, y = hx - ho, hy - ho
    if neat:
        # one shared edge for the whole block, two Green tones for the layers; no per-card outlines (they clutter)
        out.append(f'<rect x="{f(x - 6)}" y="{f(y + 5)}" width="{W}" height="{H}" rx="{r_}" fill="{K["g500"]}"/>'
                   f'<rect x="{f(x - 3)}" y="{f(y + 2.5)}" width="{W}" height="{H}" rx="{r_}" fill="{K["g300"]}"/>')
    for i in (range(2, 3) if neat else range(3)):
        g = ('' if neat else f'<rect x="{f(x - 3)}" y="{f(y + 2.5)}" width="{W}" height="{H}" rx="{r_}" fill="{K["g400"]}"/>')
        g += (
             f'<rect x="{f(x)}" y="{f(y)}" width="{W}" height="{H}" rx="{r_}" fill="{K["w"]}" stroke="{K["i200"]}" stroke-width="{2 * sw}"/>'
             f'<path d="M{f(x + 26)} {f(y + 15)}H{f(x + W - 10)}" stroke="{K["g400"]}" stroke-width="{3 if spot else 2.4}" stroke-linecap="round"/>'
             f'<circle cx="{hx}" cy="{hy}" r="4.6" fill="{K["i300"]}"/>'
             f'<path d="M{f(hx - 4.6)} {hy}A4.6 4.6 0 0 1 {f(hx + 4.6)} {hy}A4.6 3.2 0 0 0 {f(hx - 4.6)} {hy}Z" fill="{K["i400"]}"/>')
        if i == 2:
            g += glyph('a', x + W * .58, y + H * .58, 40 if spot else 34, K['g600'], sw=1.6 if spot else 1.45)
            if not spot:
                g += f'<rect x="{f(x + W * .42)}" y="{f(y + H * .8)}" width="{f(W * .36)}" height="4" rx="2" fill="{K["g200"]}"/>'
        out.append(f'<g id="card-{i}" transform="rotate({rots[i]} {hx} {hy})">{g}</g>' if rots[i] else g)
    # front half of the ring: from the hole up over the top, lit, with the one glint (metal)
    def ept(t):
        a_, b_ = ra * math.cos(t), rb * math.sin(t)
        return rcx + a_ * cr - b_ * sr, rcy + a_ * sr + b_ * cr
    p0, p1 = ept(t0), ept(math.radians(-80))
    out.append(f'<path d="M{f(p0[0])} {f(p0[1])}A{ra} {rb} {rr_} 0 0 {f(p1[0])} {f(p1[1])}" fill="none" stroke="{K["i400"]}" stroke-width="{ringw}" stroke-linecap="round"/>')
    g0, g1 = ept(math.radians(-10)), ept(math.radians(-50))
    out.append(f'<path d="M{f(g0[0])} {f(g0[1])}A{ra} {rb} {rr_} 0 0 {f(g1[0])} {f(g1[1])}" fill="none" stroke="{K["w"]}" stroke-width="{1.6 * sw}" stroke-linecap="round"/>')
    return '\n'.join(out)

svg('ringcards-neat', '6 14 140 124', ringcards(neat=True))
svg('ringcards-spot', '-6 12 148 148', ringcards(spot=True))

# =====================================================================
# 6. DOG-EARED CARD AND PENCIL (Coral). S5 weak words: a white study card (Coral card-stock edge, like the ring cards'
#    Green), a tall ruled notebook page with a Coral margin, its bottom-right corner folded up from much handling, lines of writing, one word underlined with a
#    Coral correction squiggle, and a hexagonal Coral pencil lying across the bottom corner.
# =====================================================================
def weakcard(spot=True):
    W, H, r_, ear = 94, 126, 7, 22               # a notebook page: ruled lines and a margin keep it from reading as a file icon
    x, y = 26, 22
    sw = 1.6 if spot else 1
    # the bottom-right corner (where a thumb flips the card) is folded up over the face; its back shows
    bx, by_ = x + W, y + H
    body = (f'M{x + r_} {y}H{bx - r_}Q{bx} {y} {bx} {y + r_}V{by_ - ear}L{bx - ear} {by_}'
            f'H{x + r_}Q{x} {by_} {x} {by_ - r_}V{y + r_}Q{x} {y} {x + r_} {y}Z')
    g = [f'<path d="{body}" fill="{K["c300"]}" transform="translate(-3 2.5)"/>',                        # card-stock edge
         f'<path d="{body}" fill="{K["w"]}" stroke="{K["i200"]}" stroke-width="{2 * sw}" stroke-linejoin="round"/>',
         f'<path d="M{bx} {by_ - ear}L{bx - ear + 2} {by_ - ear + 3}Q{bx - ear - 1} {by_ - ear + 4} {bx - ear} {by_ - 2}L{bx - ear} {by_}Z" '
         f'fill="{K["i100"]}" stroke="{K["i200"]}" stroke-width="{1.6 * sw}" stroke-linejoin="round"/>',
         f'<path d="M{bx - ear + 2} {by_ - ear + 3}Q{bx - ear - 1} {by_ - ear + 4} {bx - ear} {by_ - 2}" fill="none" stroke="{K["i300"]}" stroke-width="{1.2 * sw}" stroke-linecap="round"/>']
    lw = 6 if spot else 4.5
    # ruled lines and the Coral margin of notebook paper (dropped where the fold covers them)
    g.insert(2, ''.join(f'<path d="M{x + 3} {y + k}H{bx - 3 if y + k < by_ - ear else bx - ear - 1}" stroke="{K["i100"]}" stroke-width="1.6"/>' for k in range(28, H - 6, 15))
             + f'<path d="M{x + 16} {y + 3}V{by_ - 3}" stroke="{K["c200"]}" stroke-width="1.6"/>')
    # the word that keeps going wrong, underlined with a correction squiggle, and a line of its meaning below
    g.append(f'<rect x="{x + 24}" y="{y + 19}" width="46" height="{lw + 1}" rx="{(lw + 1) / 2}" fill="{K["i700"]}"/>'
             f'<path d="M{x + 23} {y + 35}q3.5 -4 7 0t7 0t7 0t7 0t7 0t7 0t7 0" fill="none" stroke="{K["c500"]}" stroke-width="{2.6 * sw if spot else 2.4}" stroke-linecap="round" stroke-linejoin="round"/>'
             f'<rect x="{x + 24}" y="{y + 49}" width="54" height="{lw}" rx="{lw / 2}" fill="{K["i300"]}"/>'
             f'<rect x="{x + 24}" y="{y + 64}" width="38" height="{lw}" rx="{lw / 2}" fill="{K["i300"]}"/>')
    out = [f'<g transform="rotate(-6 {x + W / 2} {y + H / 2})">{"".join(g)}</g>']
    # pencil along +x, then laid across the corner: three faces of the hexagon lit from above-right
    L, th = 60, 13
    p_ = [f'<path d="M0 {-th / 2}H{L}V{th / 2}H0Z" fill="{K["c500"]}"/>',
          f'<path d="M0 {-th / 2}H{L}V{-th / 6}H0Z" fill="{K["c300"]}"/>',
          f'<path d="M0 {-th / 6}H{L}V{th / 6}H0Z" fill="{K["c400"]}"/>',
          # sharpened end: bare wood cone, then the lead
          f'<path d="M{L} {-th / 2}L{L + 17} -1.4V1.4L{L} {th / 2}Z" fill="{K["s200"]}"/>',
          f'<path d="M{L} {-th / 2}L{L + 17} -1.4V0L{L} {-th / 6}Z" fill="{K["s100"]}"/>',
          f'<path d="M{L + 11.5} -2.4L{L + 18} -.6V.6L{L + 11.5} 2.4Z" fill="{K["i800"]}"/>',
          # ferrule with two ridges, eraser
          f'<rect x="-11" y="{-th / 2}" width="11" height="{th}" fill="{K["i300"]}"/>',
          f'<path d="M-7.5 {-th / 2}V{th / 2}M-3.5 {-th / 2}V{th / 2}" stroke="{K["i400"]}" stroke-width="1.4"/>',
          f'<path d="M-11 {-th / 2}H-17Q-21 {-th / 2} -21 -2V2Q-21 {th / 2} -17 {th / 2}H-11Z" fill="{K["c200"]}"/>',
          f'<path d="M-11 {-th / 2}H-17Q-21 {-th / 2} -21 -2V-1H-11Z" fill="{K["c100"]}"/>']
    # held as if writing: it comes down from the top right and its lead rests at the end of the squiggle.
    # Flipped so the lit face is the upper one.
    out.append(f'<g transform="translate(160 4) rotate(140) scale(1 -1)">{"".join(p_)}</g>')
    return '\n'.join(out)

svg('weakcard-spot', '14 -12 172 168', weakcard())

# =====================================================================
# 7. A KNOWN CARD AND ITS NEW MEANING (Blue, Sun accent). S3 new meanings: the same white study cards (Blue card-stock
#    edge); the known card in front (its letter in Ink), a second card being drawn out from behind it, up and to the
#    right, carrying the new meaning in Blue, with a Sun spark at its corner.
# =====================================================================
def newmeaning(spot=True):
    W, H, r_ = 104, 70, 9
    sw = 1.6 if spot else 1
    lw = 6 if spot else 4.5
    def card(x, y, rot, inner, id_):
        return (f'<g id="{id_}" transform="rotate({rot} {x + W / 2} {y + H / 2})">'
                f'<rect x="{x - 3}" y="{y + 2.5}" width="{W}" height="{H}" rx="{r_}" fill="{K["b400"]}"/>'
                f'<rect x="{x}" y="{y}" width="{W}" height="{H}" rx="{r_}" fill="{K["w"]}" stroke="{K["i200"]}" stroke-width="{2 * sw}"/>'
                f'{inner}</g>')
    bx, by = 52, 22                              # the new card, drawn out from behind
    back = (f'<path d="M{bx + 14} {by + 15}H{bx + W - 14}" stroke="{K["b400"]}" stroke-width="{3 if spot else 2.4}" stroke-linecap="round"/>'
            f'<rect x="{bx + 14}" y="{by + 28}" width="52" height="{lw}" rx="{lw / 2}" fill="{K["b500"]}"/>'
            f'<rect x="{bx + 14}" y="{by + 42}" width="38" height="{lw}" rx="{lw / 2}" fill="{K["b200"]}"/>')
    fx, fy = 18, 62                              # the known card
    front = glyph('a', fx + W * .5, fy + H * .44, 36 if spot else 32, K['i800'], sw=1.6 if spot else 1.45)
    front += f'<rect x="{fx + W * .32}" y="{fy + H * .74}" width="{W * .36}" height="{lw}" rx="{lw / 2}" fill="{K["i300"]}"/>'
    return '\n'.join([card(bx, by, 10, back, 'new-card'), card(fx, fy, -5, front, 'known-card'), spark(bx + W + 6, by + 2, .75 if spot else .6, id_='spark-0')])

svg('newmeaning-spot', '6 8 174 142', newmeaning())

# =====================================================================
# 4b. PAPER PLANE IN FLIGHT (Blue), Year in Review 11.3: the year's ticket, flying level to the right along its dotted
#     route and parked at the destination. Same folds as the crashed plane, nose a little up; no trail (the ticket draws
#     the route) and no dust.
# =====================================================================
def paper_plane():
    ang, nx, ny = -8, 128, 44
    ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    P = lambda x, y: (nx + x * ca - y * sa, ny + x * sa + y * ca)
    pt = lambda *xy: ' '.join(f'{f(P(*q)[0])} {f(P(*q)[1])}' for q in xy)
    Nb, A, C, B, F = (0, 0), (-104, -40), (-80, 2), (-96, 24), (-74, 12)
    wing = f'M{pt(Nb, A, C)}Z'
    return '\n'.join([
        f'<path d="M{pt(Nb, C, B)}Z" fill="{K["b500"]}"/>',                                  # keel, under the wing
        f'<path d="M{pt(C, F, B)}Z" fill="{K["b700"]}"/>',                                   # tail fold, in shadow
        f'<path d="M{pt(Nb, (-60, 12), B)}Z" fill="{K["b600"]}"/>',                          # keel's far half
        f'<path d="{wing}" fill="{K["b300"]}"/>',                                             # near wing, lit
        f'<defs><clipPath id="ppw"><path d="{wing}"/></clipPath></defs><g clip-path="url(#ppw)" stroke="{K["b200"]}" stroke-width="2">'
        + ''.join(f'<path d="M{pt((-130, -50 + k), (10, 4 + k))}"/>' for k in (12, 24)) + '</g>',   # ruled page lines
        f'<path d="M{pt((-26, -6), A, (-98, -30))}Z" fill="{K["b400"]}"/>',                 # the wing's folded-down edge
        f'<path d="M{pt((-6, 0), C)}" stroke="{K["b100"]}" stroke-width="2.2" stroke-linecap="round"/>',   # centre crease, stops short of the tip
    ])

svg('plane-fly', '16 -6 120 96', paper_plane())

# =====================================================================
# 8. ENVELOPE (Blue). E4 added words empty (open, a blank study card inside: where added words will collect),
#    O1 check your email (sealed with a Sun wax seal, flying). Its back faces us: left flap darker, right flap lighter,
#    bottom flap between; thickness on the lower left like the cards. No skew (it read as distorted on the cards).
# =====================================================================
def envelope(open_=True):
    W, H, r_ = 124, 80, 5
    x, y = 26, 70
    cx = x + W / 2
    cid = 'envo' if open_ else 'envc'
    rect = f'<rect x="{x}" y="{y}" width="{W}" height="{H}" rx="{r_}"/>'
    g = [f'<defs><clipPath id="{cid}">{rect}</clipPath></defs>',
         f'<rect x="{x - 3.5}" y="{y + 3}" width="{W}" height="{H}" rx="{r_}" fill="{K["b700"]}"/>',     # thickness
         f'<rect x="{x}" y="{y}" width="{W}" height="{H}" rx="{r_}" fill="{K["b600"]}"/>']               # inside, in shadow
    if open_:
        # the flap is hinged on the back panel's top edge: its base takes over the body's top corners, it leans back
        # (so it is short), its tip is softly rounded, and its inside is lit on the right half
        th = 44
        flap = (f'M{x} {y + r_}Q{x} {y} {x + r_} {y - 1}L{cx - 5} {y - th + 2}Q{cx} {y - th - .5} {cx + 5} {y - th + 2}'
                f'L{x + W - r_} {y - 1}Q{x + W} {y} {x + W} {y + r_}Z')
        g.append(f'<defs><clipPath id="{cid}f"><path d="{flap}"/></clipPath></defs>'
                 f'<path d="{flap}" fill="{K["b200"]}"/>'
                 f'<path d="M{cx} {y - th - 4}L{x + W + 4} {y - 4}V{y + r_}H{cx}Z" fill="{K["b100"]}" clip-path="url(#{cid}f)"/>')
        cw, ch = 70, 48                          # small and low enough that the flap shows above it
        cx0, cy0 = cx - cw / 2 + 2, y - 16
        g.append(f'<g transform="rotate(-4 {cx} {cy0 + ch / 2})">'
                 f'<rect x="{cx0 - 3}" y="{cy0 + 2.5}" width="{cw}" height="{ch}" rx="7" fill="{K["b300"]}"/>'
                 f'<rect x="{cx0}" y="{cy0}" width="{cw}" height="{ch}" rx="7" fill="{K["w"]}" stroke="{K["i200"]}" stroke-width="2"/>'
                 f'<path d="M{cx0 + 12} {cy0 + 13}H{cx0 + cw - 12}" stroke="{K["b300"]}" stroke-width="2.4" stroke-linecap="round"/></g>')
    # the flaps share the body's corners and are clipped to its rounded outline, so every edge meets
    f_ = [f'<path d="M{x} {y}L{cx - 6} {y + H * .52}L{x} {y + H}Z" fill="{K["b400"]}"/>',
          f'<path d="M{x + W} {y}L{cx + 6} {y + H * .52}L{x + W} {y + H}Z" fill="{K["b200"]}"/>',
          f'<path d="M{x} {y + H}L{cx} {y + H * .44}L{x + W} {y + H}Z" fill="{K["b300"]}"/>',
          f'<path d="M{x + 2} {y + H}L{cx} {y + H * .44}L{x + W - 2} {y + H}" fill="none" stroke="{K["b200"]}" stroke-width="1.6" stroke-linejoin="round"/>']
    if not open_:
        f_.append(f'<path d="M{x} {y}L{cx} {y + H * .6}L{x + W} {y}Z" fill="{K["b400"]}"/>'
                  f'<path d="M{x} {y}L{cx} {y + H * .6}L{x + W} {y}" fill="none" stroke="{K["b500"]}" stroke-width="1.6" stroke-linejoin="round"/>')
    g.append(f'<g clip-path="url(#{cid})">{"".join(f_)}</g>')
    if not open_:
        sy = y + H * .58
        g.append(f'<circle cx="{cx - .6}" cy="{sy + .8}" r="10.5" fill="{K["s600"]}"/><circle cx="{cx}" cy="{sy}" r="10.5" fill="{K["s400"]}"/>'
                 f'<circle cx="{cx}" cy="{sy}" r="6" fill="none" stroke="{K["s200"]}" stroke-width="2"/>')
    body = ''.join(g)
    if open_:
        return f'<g transform="rotate(-3 {cx} {y + H / 2})">{body}</g>'
    lines = (f'<g id="trail" stroke="{K["i300"]}" stroke-width="3" stroke-linecap="round"><path d="M2 {y + 6}H24M10 {y + 24}H30M0 {y + 42}H20"/></g>')
    return lines + f'<g id="envelope" transform="rotate(-12 {cx} {y + H / 2})">{body}</g>'

svg('envelope-open', '12 22 152 136', envelope(True))
svg('envelope-fly', '-4 34 172 140', envelope(False))

# =====================================================================
# 9. PODIUM (Sun). E6 leaderboard not joined (empty, a spark over the top step), E7 leaderboard not open yet (a white
#    cloth thrown over it). Three blocks in 3/4: front, lit top, darker left side. No numbers on the steps (§4.7 allows
#    only single letters on letter tiles and cards).
# =====================================================================
def podium(covered=False):
    d, dy = 14, 8                                # depth offset: back edges go up and to the left
    base = 156
    blocks = [(138, 34), (82, 72), (26, 48)]     # (x, height): right, centre, left; drawn back to front
    w = 56
    out = []
    for x, h in blocks:
        y = base - h
        out.append(f'<path d="M{x} {y}L{x - d} {y - dy}V{base - dy}L{x} {base}Z" fill="{K["s500"]}"/>'           # left side
                   f'<path d="M{x} {y}H{x + w}L{x + w - d} {y - dy}H{x - d}Z" fill="{K["s200"]}"/>'              # top
                   f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{K["s300"]}"/>'                         # front
                   f'<path d="M{x} {y + 7}H{x + w}" stroke="{K["s400"]}" stroke-width="2.4"/>'                    # trim band
                   f'<path d="M{x} {y + .8}H{x + w}" stroke="{K["s100"]}" stroke-width="1.6"/>')                 # lit front edge
    # where the steps meet, a darker seam keeps the three fronts apart
    out.append(f'<path d="M82 108V{base}M138 122V{base}" stroke="{K["s400"]}" stroke-width="1.6"/>')
    if not covered:
        out.append(spark(110, 58, .9))
        return '\n'.join(out)
    # a cloth thrown over the three: it hugs the steps (outline = the podium's silhouette, grown and rounded),
    # its left-side faces in shade, folds falling from the step edges, and a wavy hem short of the floor
    sil = '12 100 68 100 68 76 124 76 138 84 138 114 180 114 194 122 194 156 26 156 12 148'
    hem_y = base - 9
    wave = ''.join(f'Q{f(200 - 12.5 * (i + .5))} {hem_y + (5 if i % 2 else -1)} {f(200 - 12.5 * (i + 1))} {hem_y}' for i in range(16))
    keep = f'M-10 -10H220V{hem_y}{wave}Z'
    shade = '12 100 26 108 26 160 12 160Z M68 76 82 84 82 108 68 100'
    out.append(f'<defs><clipPath id="podh"><path d="M-10 -10H220V{hem_y}{wave}V-10Z"/></clipPath></defs>'
               f'<g clip-path="url(#podh)">'
               f'<polygon points="{sil}" fill="{K["i200"]}" stroke="{K["i200"]}" stroke-width="10" stroke-linejoin="round"/>'
               f'<polygon points="{sil}" fill="{K["w"]}" stroke="{K["w"]}" stroke-width="6" stroke-linejoin="round"/>'
               f'<path d="M26 108H82V160H26ZM82 84H138V160H82ZM138 122H194V160H138Z" fill="{K["i50"]}"/>'   # fronts, under the white tops
               f'<path d="M26 108H82M82 84H138M138 122H194" stroke="{K["w"]}" stroke-width="2"/>'
               f'<path d="M{shade}Z" fill="{K["i100"]}"/>'
               + ''.join(f'<path d="M{x0} {y0}Q{x0 - 2} {(y0 + hem_y) / 2} {x0 + 1} {hem_y + 6}" fill="none" stroke="{K["i100"]}" stroke-width="4" stroke-linecap="round"/>'
                         for x0, y0 in ((46, 112), (100, 90), (120, 90), (156, 126), (176, 126)))
               + '</g>'
               f'<path d="M200 {hem_y}{wave}" fill="none" stroke="{K["i200"]}" stroke-width="2" stroke-linecap="round"/>')
    # a Sun tag tied to the cloth's top corner on a string: something waiting to be opened
    out.append(f'<path d="M134 82Q150 84 152 98" fill="none" stroke="{K["i400"]}" stroke-width="1.6" stroke-linecap="round"/>'
               f'<g transform="rotate(16 154 106)"><path d="M146 100L150 96H162V116H146Z" fill="{K["s300"]}"/>'
               f'<path d="M146 100L150 96H152V116H146Z" fill="{K["s400"]}"/>'
               f'<circle cx="151" cy="101" r="1.8" fill="{K["w"]}"/></g>')
    return '\n'.join(out)

svg('podium', '4 40 200 124', podium())
svg('podium-covered', '4 40 200 124', podium(covered=True))

# =====================================================================
# 10. STAMP BOOK (Sun). S7 journey not started (Spot), E5 learning journey empty (Scene): a stamp stockbook lying open,
#     seen from the front and a little above: both page edges rise towards the spine. Sun cover with its thickness, white
#     pages printed with empty stamp places (perforated edges are what say "stamp"), pages curl into the spine, cream
#     page edges at the near side, and the first stamp lying loose on the right page. No dashed slots: they read as UI placeholders.
# =====================================================================
def stampbook(spot=False):
    def bez(p0, p1, p2, p3, u):
        m = 1 - u
        return (m ** 3 * p0[0] + 3 * m * m * u * p1[0] + 3 * m * u * u * p2[0] + u ** 3 * p3[0],
                m ** 3 * p0[1] + 3 * m * m * u * p1[1] + 3 * m * u * u * p2[1] + u ** 3 * p3[1])
    def mirror(pts):
        return [(200 - x, y) for x, y in pts]
    # left page, spine to outer edge: far (top) and near (bottom) edges both rise towards the spine
    TOP = ((100, 66), (86, 55), (58, 55), (34, 63))
    BOT = ((100, 140), (86, 128), (56, 128), (28, 136))
    def pt(t, u, side):
        a_, b_ = bez(*TOP, u), bez(*BOT, u)
        x, y = a_[0] + (b_[0] - a_[0]) * t, a_[1] + (b_[1] - a_[1]) * t
        return (200 - x, y) if side > 0 else (x, y)
    def band(t0, t1, u0, u1, side, n=14):
        up = [pt(t0, u0 + (u1 - u0) * i / n, side) for i in range(n + 1)]
        dn = [pt(t1, u0 + (u1 - u0) * i / n, side) for i in reversed(range(n + 1))]
        return ' '.join(f'{f(x)},{f(y)}' for x, y in up + dn)
    out = []
    for side in (-1, 1):
        sx = (lambda pts: pts) if side < 0 else mirror
        # cover: a little larger than the page, with its thickness at the near edge
        cv = sx([(100, 60), (84, 47), (52, 47), (25, 56), (19, 144), (54, 136), (86, 136), (100, 149)])
        out.append(f'<path d="M{f(cv[0][0])} {cv[0][1]}C{f(cv[1][0])} {cv[1][1]} {f(cv[2][0])} {cv[2][1]} {f(cv[3][0])} {cv[3][1]}'
                   f'L{f(cv[4][0])} {cv[4][1]}C{f(cv[5][0])} {cv[5][1]} {f(cv[6][0])} {cv[6][1]} {f(cv[7][0])} {cv[7][1]}Z" '
                   f'fill="{K["s400"] if side < 0 else K["s300"]}"/>')
        out.append(f'<path d="M{f(cv[4][0])} {cv[4][1]}C{f(cv[5][0])} {cv[5][1]} {f(cv[6][0])} {cv[6][1]} {f(cv[7][0])} {cv[7][1]}V{cv[7][1] + 5}'
                   f'C{f(cv[6][0])} {cv[6][1] + 5} {f(cv[5][0])} {cv[5][1] + 5} {f(cv[4][0])} {cv[4][1] + 5}Z" fill="{K["s600"] if side < 0 else K["s500"]}"/>')
        # page block: the stacked edges of the pages at the near side, cream
        bl = sx([BOT[3], BOT[2], BOT[1], BOT[0]])
        out.append(f'<path d="M{f(bl[0][0])} {bl[0][1]}C{f(bl[1][0])} {bl[1][1]} {f(bl[2][0])} {bl[2][1]} {f(bl[3][0])} {bl[3][1]}V{bl[3][1] + 6}'
                   f'C{f(bl[2][0])} {bl[2][1] + 6} {f(bl[1][0])} {bl[1][1] + 6} {f(bl[0][0])} {bl[0][1] + 6}Z" fill="{K["s100"]}"/>'
                   f'<path d="M{f(bl[0][0])} {bl[0][1] + 3}C{f(bl[1][0])} {bl[1][1] + 3} {f(bl[2][0])} {bl[2][1] + 3} {f(bl[3][0])} {bl[3][1] + 3}" fill="none" stroke="{K["s200"]}" stroke-width="1.2"/>')
        # the page
        out.append(f'<polygon points="{band(0, 1, 0, 1, side, 24)}" fill="{K["w"]}"/>')
        # empty stamp places printed on the page (2 × 2), pale paper with the stamp's punched outline, the
        # one shape that says "stamp". They follow the page's curve.
        for (t0, t1) in ((.13, .45), (.55, .87)):
            for (u0, u1) in ((.2, .52), (.6, .9)):
                sides = [lambda q, t=t0, a=u0, b=u1: pt(t, a + (b - a) * q, side), lambda q, a=t0, b=t1, u=u1: pt(a + (b - a) * q, u, side),
                         lambda q, t=t1, a=u1, b=u0: pt(t, a + (b - a) * q, side), lambda q, a=t1, b=t0, u=u0: pt(a + (b - a) * q, u, side)]
                # u runs from the spine outwards, so the left page's outline goes counter-clockwise
                out.append(f'<path d="{perforated(sides, (4, 4, 4, 4), 1.5, 1 if side < 0 else 0)}" fill="{K["s200"] if spot else K["s100"]}"/>')
        # the page curls down into the spine
        out.append(f'<polygon points="{band(0, 1, 0, .1, side)}" fill="{K["i200"] if side < 0 else K["i100"]}" fill-opacity=".7"/>')
    # the first stamp, loose on the right page, about to go in
    out.append(postage(118, 78, 36, 43, 14, K['s400'], K['s600'], K['s50']))
    return '\n'.join(out)

svg('stampbook', '12 38 176 126', stampbook())
svg('stampbook-spot', '12 38 176 126', stampbook(spot=True))

# =====================================================================
# 11. TIER BADGES (S8 and the Tier card). One emblem (an open book) on every Tier; the frame's shape and colour step up with the Tier, so
#      the set reads as ranks down to a leaderboard row. Tier colours are their own palette (TIER), used nowhere else;
#      they avoid Green (review), Coral (error) and Grape (Premium). Each tone set: edge, rim, panel shade, panel, emblem.
# =====================================================================
TIER = dict(
    none=('#C8C8D0', '#E2E2E7', '#EFEFF2', '#F7F7F9', None),
    clay=('#8A4F33', '#C27A52', '#D99470', '#EBB491', '#93533A'),
    tangerine=('#B4530C', '#EE7A1C', '#FB9640', '#FFB571', '#BF5A0E'),
    teal=('#0E6E66', '#1FA396', '#38BDAF', '#6FD6CB', '#0F716A'),
    sky=('#1C679C', '#3894D4', '#56AEE8', '#87C9F3', '#1E6596'),
    rose=('#A62B66', '#DB4F92', '#EC70AC', '#F6A1C9', '#A8306B'),
    indigo=('#2E3796', '#4F5ED3', '#6B79E6', '#A0AAF4', '#323C9C'),
    gold=(K['s700'], K['s500'], K['s400'], K['s300'], K['s700']),
)

def tier_shape(kind):
    """Outline of a frame in a 100 × 108 box centred on (50, 54)."""
    cx, cy = 50, 54
    if kind == 'shield':
        return 'M12 20Q12 10 22 10H78Q88 10 88 20V56Q88 90 50 102Q12 90 12 56Z'
    if kind == 'pointed':
        return 'M12 18Q12 10 20 10H80Q88 10 88 18V50Q88 80 50 104Q12 80 12 50Z'
    if kind == 'hexagon':
        pts = [(cx + 47 * math.cos(math.radians(-90 + 60 * k)), cy + 47 * math.sin(math.radians(-90 + 60 * k))) for k in range(6)]
    elif kind == 'concave':                      # octagon whose sides curve in, like an award plaque
        pts = [(cx + 47 * math.cos(math.radians(22.5 + 45 * k)), cy + 47 * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
        mids = [(cx + 41 * math.cos(math.radians(45 + 45 * k)), cy + 36 * math.sin(math.radians(45 + 45 * k))) for k in range(8)]
        return f'M{f(pts[0][0])} {f(pts[0][1])}' + ''.join(f'Q{f(mx)} {f(my)} {f(x)} {f(y)}' for (mx, my), (x, y) in zip(mids, pts[1:] + pts[:1])) + 'Z'
    elif kind == 'star8':                        # two squares, one turned 45°
        pts = [(cx + (48 if k % 2 == 0 else 39) * math.cos(math.radians(-90 + 22.5 * k)),
                cy + (48 if k % 2 == 0 else 39) * math.sin(math.radians(-90 + 22.5 * k))) for k in range(16)]
    elif kind == 'octagon':
        pts = [(cx + 46 * math.cos(math.radians(22.5 + 45 * k)), cy + 46 * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
    if kind == 'rosette':                                        # rosette: 16 small round lobes
        n, R = 16, 42
        pts = [(cx + R * math.cos(math.radians(-90 + 360 / n * k)), cy + R * math.sin(math.radians(-90 + 360 / n * k))) for k in range(n)]
        r = R * math.sin(math.pi / n) * 1.1
        return f'M{f(pts[0][0])} {f(pts[0][1])}' + ''.join(f'A{f(r)} {f(r)} 0 0 1 {f(x)} {f(y)}' for x, y in pts[1:] + pts[:1]) + 'Z'
    return 'M' + 'L'.join(f'{f(x)} {f(y)}' for x, y in pts) + 'Z'

def mix(a, b, t):
    """`a` blended toward `b` by t (0..1): a solid colour stands in for opacity, which Android vectors lack."""
    return '#' + ''.join(f'{round(int(a[i:i + 2], 16) * (1 - t) + int(b[i:i + 2], 16) * t):02X}' for i in (1, 3, 5))

def map_path(d, s=1, tx=0, ty=0):
    """Absolute path `d` under x → s·x + tx, y → s·y + ty, so clip paths need no transform (Android ignores one there)."""
    out, nums = [], lambda t: [float(v) for v in re.findall(r'-?[\d.]+', t)]
    for cmd, args in re.findall(r'([MLQCAHVZ])([^MLQCAHVZ]*)', d):
        v = nums(args)
        if cmd == 'H': v = [s * x + tx for x in v]
        elif cmd == 'V': v = [s * y + ty for y in v]
        elif cmd == 'A': v = [s * v[0], s * v[1], v[2], v[3], v[4], s * v[5] + tx, s * v[6] + ty]
        else: v = [s * c + (tx if i % 2 == 0 else ty) for i, c in enumerate(v)]
        out.append(cmd + ' '.join(f(c) for c in v))
    return ''.join(out)

def tier_badge(tone, kind):
    edge, rim, shade, panel, ink = TIER[tone]
    d, cid = tier_shape(kind), f'tb-{tone}-{kind}'
    round_panel = kind in ('rosette', 'star8')   # a plain round panel inside lobes and points
    pd = 'M50 21A33 33 0 1 1 50 87A33 33 0 1 1 50 21Z' if round_panel else map_path(d, .76, 50 * .24, 54 * .24)
    lit = mix(panel, K['w'], .55)
    # the panel: a lit strip along its top and right edges (light from the right), then the face with its shade
    # band down the left; the strip follows the frame's own shape
    out = [f'<defs><clipPath id="{cid}"><path d="{pd}"/></clipPath>'
           f'<clipPath id="{cid}-in"><path d="{map_path(pd, 1, -2.4, 2.4)}"/></clipPath></defs>',
           # thickness: the frame swept along the offset, so its sides join every corner of the face
           f'<g fill="{edge}" stroke="{edge}" stroke-width="3" stroke-linejoin="round">'
           + ''.join(f'<path d="{d}" transform="translate({f(-3.5 * k / 10)} {f(4.5 * k / 10)})"/>' for k in range(1, 11)) + '</g>',
           f'<path d="{d}" fill="{rim}" stroke="{rim}" stroke-width="3" stroke-linejoin="round"/>',
           f'<g clip-path="url(#{cid})"><path d="{pd}" fill="{lit}"/>'
           f'<g clip-path="url(#{cid}-in)"><path d="{pd}" fill="{shade}"/>'
           f'<path d="{map_path(pd, 1, 5, -4)}" fill="{panel}"/></g></g>']
    if ink:
        out.append(open_book(ink, panel))
    return '\n'.join(out)

def open_book(ink, cut):
    """The emblem: pages curving up from the gutter over a dark cover that shows as the book's thickness,
    two faint lines of text on each page and a ribbon bookmark hanging from the gutter. Engraved, not stuck on:
    every colour is pre-blended toward the panel (the look of 77% opacity) and the pages are tinted by the Tier."""
    sink = .235
    ink_ = mix(ink, cut, sink)
    paper = mix(mix(cut, K['w'], .6), cut, sink)
    line = mix(paper, ink, .27)
    page = lambda sx: (f'M{50 - sx} 43Q{50 - 9 * (1 if sx > 0 else -1) - sx} 35.5 {50 - 23 * (1 if sx > 0 else -1) - sx} 38.5'
                       f'V64.5Q{50 - 11 * (1 if sx > 0 else -1) - sx} 62 {50 - sx} 68.5Z')
    txt = lambda y, side: (f'<path d="M{50 - side * 20} {y}Q{50 - side * 11} {y - 2.6} {50 - side * 4} {y + 2}" fill="none" '
                           f'stroke="{line}" stroke-width="2" stroke-linecap="round"/>')
    return (f'<g transform="translate(50 56) scale(.9) translate(-50 -56)">'
            # ribbon first: it comes out from under the pages at the gutter
            f'<path d="M53.5 64V81L56.5 78L59.5 81V63Z" fill="{ink_}"/>'
            # cover: wider and lower than the pages, so it shows as the book's edge and spine
            f'<path d="M50 74.5Q38 67.5 23 70.5V41Q37 38 50 46Q63 38 77 41V70.5Q62 67.5 50 74.5Z" fill="{ink_}"/>'
            # the page block's edges: a light strip between the top page and the cover
            f'<path d="M48.5 71.6Q38 65.4 25.5 67.4M51.5 71.6Q62 65.4 74.5 67.4" fill="none" stroke="{paper}" stroke-width="1.4" stroke-linecap="round"/>'
            f'<g fill="{paper}"><path d="{page(1)}"/><path d="{page(-1)}"/></g>'
            + txt(47.5, 1) + txt(55.5, 1) + txt(47.5, -1) + txt(55.5, -1) +
            '</g>')

TIER_SET = [('tier-0', 'none', 'shield'), ('tier-1', 'clay', 'shield'), ('tier-2', 'tangerine', 'pointed'),
            ('tier-3', 'teal', 'hexagon'), ('tier-4', 'sky', 'octagon'), ('tier-5', 'rose', 'concave'),
            ('tier-6', 'indigo', 'star8'), ('tier-7', 'gold', 'rosette')]
for name, tone, kind in TIER_SET:
    extra = spark(90, 12, .9) + spark(10, 86, .55) if name == 'tier-7' else ''
    svg(name + '-spot', '-2 0 104 112', tier_badge(tone, kind) + extra)

# =====================================================================
# 12. DESK CALENDAR (Blue, Sun accent). Onboarding's Routine step (Spot): a calendar board, its thickness on the lower
#     left, a white page (Blue month band, a grid of small day squares, today ringed in Sun), and a metal coil binding
#     across the top, each loop running into a punched hole.
# =====================================================================
def calendar(spot=True):
    sw = 1.6 if spot else 1
    x, y, W, H = 58, 46, 94, 100
    out = []
    # the board's thickness shows on the lower left, like the cards'; a tent side read as a stray shape
    g = [f'<rect x="{x - 3.5}" y="{y + 3}" width="{W}" height="{H}" rx="7" fill="{K["b700"]}"/>',
         f'<rect x="{x}" y="{y}" width="{W}" height="{H}" rx="7" fill="{K["b500"]}"/>',
         f'<rect x="{x + 6}" y="{y + 12}" width="{W - 12}" height="{H - 18}" rx="4" fill="{K["w"]}"/>',
         f'<path d="M{x + 6} {y + 16}Q{x + 6} {y + 12} {x + 10} {y + 12}H{x + W - 10}Q{x + W - 6} {y + 12} {x + W - 6} {y + 16}V{y + 30}H{x + 6}Z" fill="{K["b300"]}"/>']
    if not spot:
        g.append(f'<rect x="{x + 14}" y="{y + 18}" width="30" height="5" rx="2.5" fill="{K["b600"]}"/>')
    # days: 4 × 3 small squares, today ringed in Sun
    for i in range(12):
        dx, dy = x + 16 + (i % 4) * 19, y + 40 + (i // 4) * 17
        if i == 6:
            g.append(f'<circle cx="{dx + 4}" cy="{dy + 4}" r="{9 if spot else 8}" fill="{K["s200"]}"/>'
                     f'<rect x="{dx}" y="{dy}" width="8" height="8" rx="2" fill="{K["s500"]}"/>')
        else:
            g.append(f'<rect x="{dx}" y="{dy}" width="8" height="8" rx="2" fill="{K["i200"] if i < 6 else K["i100"]}"/>')
    # coil binding: each loop comes out of a punched hole in front, arches over the top edge and goes down behind the
    # board, towards the lower left like the board's own thickness. The behind part is drawn before the board (so the board hides it), the front part after.
    back, front = [], []
    for k in range(5):
        cxk = x + 16 + k * 15.5
        back.append(f'<path d="M{f(cxk - 1.5)} {y - 5}Q{f(cxk - 4)} {y - 3} {f(cxk - 4)} {y + 3}" fill="none" stroke="{K["i700"]}" stroke-width="3.2" stroke-linecap="round"/>')
        front.append(f'<circle cx="{f(cxk)}" cy="{y + 6}" r="2.6" fill="{K["b700"]}"/>'
                     f'<path d="M{f(cxk)} {y + 6}Q{f(cxk + 1)} {y - 6} {f(cxk - 1.5)} {y - 5}" fill="none" stroke="{K["i500"]}" stroke-width="3.2" stroke-linecap="round"/>'
                     f'<path d="M{f(cxk + .6)} {y + 1}Q{f(cxk + 1.1)} {y - 4} {f(cxk - .2)} {y - 4.6}" fill="none" stroke="{K["i300"]}" stroke-width="1.1" stroke-linecap="round"/>')
    g = back + g + front
    out.append(f'<g transform="rotate(-4 {x + W / 2} {y + H / 2})">{"".join(g)}</g>')
    return '\n'.join(out)

svg('calendar-spot', '44 32 118 124', calendar())

# =====================================================================
# 13. SMALL HIGHLIGHT ART for the Learning Journey's Activity block (48 × 44, decoration only, bold like Spots).
#     Stamps (Blue, days learned): two postage stamps like the stamp book's, the back one paler so the front outline stays clear.
#     Trophy (Sun, busiest day): a cup in 3/4 with an elliptical rim (its inside darker), shaded bowl with one glint,
#     handles joined to the bowl at both ends, a neck and a two-step base with thickness.
# =====================================================================
def stamps():
    return (postage(5, 13, 27, 32, -12, K['b100'], K['b300'], K['b50'])
            + postage(25, 8, 30, 36, 7, K['b200'], K['b700'], K['b200']))

def trophy():
    cx, rim, ry = 32, 12, 4
    bowl = f'M{cx - 14} {rim}Q{cx - 14} {rim + 26} {cx} {rim + 30}Q{cx + 14} {rim + 26} {cx + 14} {rim}Z'
    out = [  # handles: each joins the bowl near the rim and again lower down
           f'<path d="M{cx - 13} {rim + 4}C{cx - 24} {rim + 2} {cx - 24} {rim + 18} {cx - 9} {rim + 20}" fill="none" stroke="{K["s500"]}" stroke-width="3.6" stroke-linecap="round"/>',
           f'<path d="M{cx + 13} {rim + 4}C{cx + 24} {rim + 2} {cx + 24} {rim + 18} {cx + 9} {rim + 20}" fill="none" stroke="{K["s400"]}" stroke-width="3.6" stroke-linecap="round"/>',
           f'<defs><clipPath id="trb"><path d="{bowl}"/></clipPath></defs>',
           f'<path d="{bowl}" fill="{K["s300"]}"/>',
           f'<g clip-path="url(#trb)"><ellipse cx="{cx - 15}" cy="{rim + 14}" rx="9" ry="22" fill="{K["s400"]}"/></g>',      # left side in shade
           f'<path d="M{cx + 8} {rim + 6}Q{cx + 9} {rim + 15} {cx + 6} {rim + 22}" fill="none" stroke="{K["w"]}" stroke-width="2.4" stroke-linecap="round"/>',  # one glint
           f'<ellipse cx="{cx}" cy="{rim}" rx="14" ry="{ry}" fill="{K["s200"]}"/>',
           f'<ellipse cx="{cx}" cy="{rim + .6}" rx="11" ry="{ry - 1.4}" fill="{K["s500"]}"/>',                                    # inside
           # neck and a two-step base, each with its thickness on the left
           f'<rect x="{cx - 3}" y="{rim + 28}" width="6" height="6" fill="{K["s500"]}"/><rect x="{cx - 3}" y="{rim + 28}" width="2.4" height="6" fill="{K["s600"]}"/>',
           f'<rect x="{cx - 9}" y="{rim + 34}" width="18" height="5" rx="1.5" fill="{K["s300"]}"/><rect x="{cx - 9}" y="{rim + 34}" width="4" height="5" rx="1.5" fill="{K["s400"]}"/>',
           f'<rect x="{cx - 12}" y="{rim + 39}" width="24" height="5" rx="1.5" fill="{K["s400"]}"/><rect x="{cx - 12}" y="{rim + 39}" width="5" height="5" rx="1.5" fill="{K["s500"]}"/>',
           f'<path d="M{cx - 9} {rim + 34.6}H{cx + 9}" stroke="{K["s200"]}" stroke-width="1.2"/>']
    return '\n'.join(out)

svg('stamps-small', '0 2 60 52', stamps())
svg('trophy-small', '4 4 56 52', trophy())

# =====================================================================
# 14. PLANNER (Blue, Sun accent). 0b.8 create account (small Scene): the plan just made, kept. A closed notebook
#     standing in 3/4 like the mic (back offset up-left): Blue front cover with a white label, darker spine on the left,
#     cream page edges on top, an Ink elastic band down the cover and over the top edge, and a Sun ribbon bookmark
#     coming out from under the bottom edge.
# =====================================================================
def planner():
    x0, y0, x1, y1, dx, dy = 60, 34, 140, 144, -13, -8
    rib = 96
    out = [  # bookmark ribbon first: the cover's bottom edge hides where it comes out
           f'<path d="M{rib} {y1 - 6}V{y1 + 18}L{rib + 5} {y1 + 13}L{rib + 10} {y1 + 18}V{y1 - 6}Z" fill="{K["s400"]}"/>',
           f'<path d="M{rib + 5} {y1 - 6}V{y1 + 13}L{rib + 10} {y1 + 18}V{y1 - 6}Z" fill="{K["s300"]}"/>',
           f'<rect x="{rib}" y="{y1}" width="10" height="3" fill="{K["s600"]}"/>',
           # spine (left face) with two raised bands
           f'<path d="M{x0} {y0}L{x0 + dx} {y0 + dy}V{y1 + dy}L{x0} {y1}Z" fill="{K["b700"]}"/>',
           f'<path d="M{x0} {y0 + 14}L{x0 + dx} {y0 + 14 + dy}V{y0 + 19 + dy}L{x0} {y0 + 19}ZM{x0} {y1 - 19}L{x0 + dx} {y1 - 19 + dy}V{y1 - 14 + dy}L{x0} {y1 - 14}Z" fill="{K["b600"]}"/>',
           # top face: back cover edge, cream pages with their lines, front cover edge
           f'<path d="M{x0} {y0}H{x1}L{x1 + dx} {y0 + dy}H{x0 + dx}Z" fill="{K["b600"]}"/>',
           f'<path d="M{x0 - 2} {y0 - 1.5}H{x1 - 3}L{x1 + dx + 1} {y0 + dy + 1.6}H{x0 + dx + 1}Z" fill="{K["s50"]}"/>',
           ''.join(f'<path d="M{f(x0 + dx * k + 1)} {f(y0 + dy * k)}H{f(x1 + dx * k - 3)}" stroke="{K["s200"]}" stroke-width=".9"/>' for k in (.3, .55, .8)),
           # front cover, its lit top and right edges, the label
           # square where it meets the spine and the top, rounded only at the free bottom-right corner
           f'<path d="M{x0} {y0}H{x1}V{y1 - 4}Q{x1} {y1} {x1 - 4} {y1}H{x0}Z" fill="{K["b500"]}"/>',
           f'<path d="M{x0 + 1} {y0 + 1}H{x1 - 1}V{y1 - 4}" fill="none" stroke="{K["b400"]}" stroke-width="2" stroke-linejoin="round"/>',
           f'<rect x="{x0 + 14}" y="{y0 + 22}" width="40" height="26" rx="3" fill="{K["w"]}"/>',
           f'<rect x="{x0 + 20}" y="{y0 + 29}" width="26" height="4.5" rx="2.25" fill="{K["b500"]}"/>',
           f'<rect x="{x0 + 20}" y="{y0 + 38}" width="18" height="4" rx="2" fill="{K["i300"]}"/>',
           # elastic band: down the front, and over the top edge to the back
           f'<rect x="{x1 - 16}" y="{y0}" width="5" height="{y1 - y0}" fill="{K["i800"]}"/>',
           f'<path d="M{x1 - 16} {y0}L{x1 - 16 + dx} {y0 + dy}H{x1 - 11 + dx}L{x1 - 11} {y0}Z" fill="{K["i700"]}"/>',
           f'<rect x="{x1 - 14.6}" y="{y0 + 2}" width="1.4" height="{y1 - y0 - 4}" fill="{K["i700"]}"/>']
    return '\n'.join(out)

# =====================================================================
# 15. TUMBLED LETTER CUBES (Coral accent). 3.7 not a word (small Scene, in a sheet): the letter cubes of the jar,
#     fallen in a heap with letters that spell nothing, and one Coral cube on top with a "?".
# =====================================================================
def tumble():
    back = [(40, 88, 't', 16), (70, 90, 's', -10)]               # the upper cubes lie further back
    front = [(24, 114, 'w', -14), (54, 118, 'r', 8), (84, 114, 'n', -5)]
    out = [cube(x, y, 26, WHITE, ch, rot, outline=K['i200']) for x, y, ch, rot in back + front]
    out.append(cube(104, 80, 30, CORAL, '?', 12, ink=K['w']))   # resting on top of the heap
    return '\n'.join(out)

svg('planner', '30 12 128 160', planner())
svg('tumble', '14 60 136 92', tumble())

# =====================================================================
# 16. TREASURE CHEST OF WORD CARDS (Grape, Sun trim; Premium only, §4.1). Seen in 3/4 like the mic (back offset
#     up-left: the left end in shade). Domed lid, Sun straps and lock plate, a Sun base trim.
#     closed (Spot, the Profile's upgrade card) · peek (the paywall: lid lifted, word cards peeking out of the gap)
#     · open (code redeemed: lid thrown back showing its inside, word cards standing up out of the chest, Sun sparks).
# =====================================================================
def chest(state='closed', phi=None, extras=True):
    # A simple solid projected like the rest of the set: X right, Y up, Z back; depth moves (dx, dy) on screen, so the
    # left end shows, in shade. The lid is a thick rim (as wide as the body) with the dome set `ti` in from its edges;
    # it turns about the body's back top edge.
    x0, yb, W, Hb, D, dx, dy = 52, 154, 98, 46, 54, -26, -15
    t = 4.5                                       # wall thickness of the body and of the lid's rim
    ti = 0                                        # the dome is flush with the rim: the rim is a band, not a step
    def P(X, Y, Z):
        return (x0 + X + Z / D * dx, yb - Y + Z / D * dy)
    def poly(pts, fill):
        return f'<polygon points="{" ".join(f"{f(x)},{f(y)}" for x, y in pts)}" fill="{fill}" stroke="{fill}" stroke-width=".5" stroke-linejoin="round"/>'
    def faces_us(p1, p2):
        (z1, y1), (z2, y2) = p1, p2
        q = [P(0, y1, z1), P(10, y1, z1), P(10, y2, z2)]
        return (q[1][0] - q[0][0]) * (q[2][1] - q[0][1]) - (q[1][1] - q[0][1]) * (q[2][0] - q[0][0]) < 0
    def quad(xa, xb, p1, p2, fill):
        (z1, y1), (z2, y2) = p1, p2
        return poly([P(xa, y1, z1), P(xb, y1, z1), P(xb, y2, z2), P(xa, y2, z2)], fill)
    def side(X, ps, fill):
        return poly([P(X, y, z) for z, y in ps], fill)
    straps, sw_ = (20, W - 20), 8
    lip, rise, n = 9, 22, 18
    phi = {'closed': 0, 'peek': 26, 'open': 112}[state] if phi is None else phi
    c, sn = math.cos(math.radians(phi)), math.sin(math.radians(phi))
    turn = lambda z, y: (D + (z - D) * c + (y - Hb) * sn, Hb - (z - D) * sn + (y - Hb) * c)
    # the rim's cross-section corners, and the dome's profile (set in by ti at the front and the back)
    r0, r1, r2, r3 = [turn(z, y) for z, y in ((0, Hb), (0, Hb + lip), (D, Hb + lip), (D, Hb))]
    dome = [turn(ti + (D - 2 * ti) * (.5 - .5 * math.cos(math.pi * i / n)), Hb + lip + rise * math.sin(math.pi * i / n))
            for i in range(n + 1)]
    segs = range(n)
    DL, DR = ti, W - ti                           # the dome's ends
    up = lambda i: (dome[i + 1][0] - dome[i][0]) > abs(dome[i + 1][1] - dome[i][1]) * .7

    def strap_band(xa, xb, ps):
        return [P(xa, y, z) for z, y in ps] + [P(xb, y, z) for z, y in reversed(ps)]

    def lid_outside():
        g = [quad(0, W, r1, r2, K['p300'])]                                        # the rim's top: a lit ledge
        vis = [i for i in segs if faces_us(dome[i], dome[i + 1])]
        for i in reversed(vis):
            g.append(quad(DL, DR, dome[i], dome[i + 1], K['p300'] if up(i) else K['p400']))
        pts = [dome[i] for i in vis] + [dome[vis[-1] + 1]]
        top = [dome[i] for i in vis if up(i)]
        top = top + [dome[vis[-1] + 1]] if top else []
        for sx in straps:
            xa, xb = sx - sw_ / 2, sx + sw_ / 2
            g.append(poly(strap_band(xa, xb, pts), K['s400']))
            if top:
                g.append(poly(strap_band(xa, xb, top), K['s300']))
            g.append(poly(strap_band(xa, xa + 2.4, pts), K['s600']))
        g.append(side(DL, dome, K['p600']))                                        # the dome's left end, in shade
        # the rim: front face, its straps, the left face; a dark seam under it
        g.append(quad(0, W, r0, r1, K['p500']))
        for sx in straps:
            g.append(quad(sx - sw_ / 2, sx + sw_ / 2, r0, r1, K['s400']))
            g.append(quad(sx - sw_ / 2, sx - sw_ / 2 + 2.4, r0, r1, K['s600']))
        g.append(side(0, [r0, r1, r2, r3], K['p700']))
        (za, ya) = r0
        g.append(poly([P(0, ya, za), P(W, ya, za), P(W, ya + 1.6, za), P(0, ya + 1.6, za)], K['p800']))
        g.append(poly([P(0, ya, za), P(0, ya + 1.6, za), P(0, ya + 1.6, za + D), P(0, ya, za + D)], K['p800']) if phi == 0 else '')
        return ''.join(g)

    def lid_inside():
        if phi < 90:
            # barely lifted: the lid's underside fills the gap seen from the front and the left; the right-hand gap
            # stays open (we look out through it)
            return poly([P(0, Hb, 0), P(0, Hb, D), P(0, r0[1], r0[0]), P(W, r0[1], r0[0]), P(W, Hb, D)], K['p800'])
        g = [side(DR, dome, K['p800'])]                                         # right end, seen from inside
        for i in sorted(segs, key=lambda i: -(dome[i][0] + dome[i + 1][0])):
            g.append(quad(DL, DR, dome[i], dome[i + 1], K['p700']))
        g.append(quad(DL + 6, DR - 6, dome[3], dome[-4], K['p800']))               # the lining
        g.append(side(DL, dome, K['p600']))
        # the rim seen from its open side: a thick frame round the dome's mouth
        rp = lambda X, Z: P(X, *reversed(turn(Z, Hb)))
        o_ = [rp(0, 0), rp(W, 0), rp(W, D), rp(0, D)]
        i_ = [rp(t, t), rp(W - t, t), rp(W - t, D - t), rp(t, D - t)]
        tones = [K['p400'], K['p400'], K['p300'], K['p500']]                         # front, right, back, left edge
        for k in range(4):
            g.append(poly([o_[k], o_[(k + 1) % 4], i_[(k + 1) % 4], i_[k]], tones[k]))
        for sx in straps:                                                           # the straps wrap onto the frame
            g.append(poly([rp(sx - sw_ / 2, 0), rp(sx + sw_ / 2, 0), rp(sx + sw_ / 2, t), rp(sx - sw_ / 2, t)], K['s400']))
        if faces_us(r0, r1):
            g.append(quad(0, W, r0, r1, K['p300']))
        g.append(side(0, [r0, r1, r2, r3], K['p600']))
        return ''.join(g)

    def card(x, y, rot, ch, h=60, id_=None):
        return (f'<g{f' id="{id_}"' if id_ else ''} transform="rotate({rot} {f(x + 17)} {f(y + 22)})">'
                f'<rect x="{f(x - 3)}" y="{f(y + 1.5)}" width="34" height="{h}" rx="5" fill="{K["i200"]}"/>'
                f'<rect x="{f(x)}" y="{f(y)}" width="34" height="{h}" rx="5" fill="{K["w"]}"/>'
                + glyph(ch, x + 17, y + 17, 20, K['p600'], sw=1.8) +
                f'<rect x="{f(x + 9)}" y="{f(y + 30)}" width="16" height="3.6" rx="1.8" fill="{K["p200"]}"/></g>')

    out = []
    open_ = state != 'closed'
    if open_:   # lifted: the lid's inside shows under it (peek) or faces us (open)
        out.append(lid_inside())
    if open_:
        out.append(poly([P(t, Hb, t), P(W - t, Hb, t), P(W - t, Hb, D - t), P(t, Hb, D - t)], K['p900']))
        out.append(poly([P(W - t, Hb, t), P(W - t, Hb, D - t), P(W - t, Hb - 16, D - t), P(W - t, Hb - 16, t)], K['p800']))
        out.append(poly([P(0, Hb, D), P(W, Hb, D), P(W - t, Hb, D - t), P(t, Hb, D - t)], K['p300']))
        out.append(poly([P(W, Hb, 0), P(W, Hb, D), P(W - t, Hb, D - t), P(W - t, Hb, t)], K['p300']))
        cx_, cy_ = P(W / 2, Hb, D / 2)
        if state == 'open':
            cards = [(cx_ - 50, cy_ - 46, -15, 'a'), (cx_ - 17, cy_ - 58, 3, 'w'), (cx_ + 15, cy_ - 44, 17, 'o')]
        else:
            cards = [(cx_ - 40, cy_ - 23, -9, 'a'), (cx_ - 14, cy_ - 27, 1, 'w'), (cx_ + 10, cy_ - 22, 8, 'o')]
        out += [card(*cc, id_=f'card-{i}') for i, cc in enumerate(cards)] if extras else []
        out.append(poly([P(0, Hb, 0), P(W, Hb, 0), P(W - t, Hb, t), P(t, Hb, t)], K['p300']))
        out.append(poly([P(0, Hb, 0), P(t, Hb, t), P(t, Hb, D - t), P(0, Hb, D)], K['p400']))
    # ---- body: left end in shade, front, straps, Sun base trim ----
    out.append(poly([P(0, 0, 0), P(0, Hb, 0), P(0, Hb, D), P(0, 0, D)], K['p700']))
    out.append(poly([P(0, 0, 0), P(0, 8, 0), P(0, 8, D), P(0, 0, D)], K['s600']))
    out.append(poly([P(0, 0, 0), P(W, 0, 0), P(W, Hb, 0), P(0, Hb, 0)], K['p500']))
    out.append(poly([P(0, 0, 0), P(W, 0, 0), P(W, 8, 0), P(0, 8, 0)], K['s400']))
    out.append(poly([P(0, 8, 0), P(W, 8, 0), P(W, 10, 0), P(0, 10, 0)], K['p600']))
    for sx in straps:
        out.append(poly([P(sx - sw_ / 2, 8, 0), P(sx + sw_ / 2, 8, 0), P(sx + sw_ / 2, Hb, 0), P(sx - sw_ / 2, Hb, 0)], K['s400']))
        out.append(poly([P(sx - sw_ / 2, 8, 0), P(sx - sw_ / 2 + 2.4, 8, 0), P(sx - sw_ / 2 + 2.4, Hb, 0), P(sx - sw_ / 2, Hb, 0)], K['s600']))
    if phi < 90:
        out.append(lid_outside())
    # lock: one plate straddling the seam, the same in every state; lifted, its top half rides on the lid's rim
    cx, pw, k = x0 + W / 2, 11, 3
    seam = yb - Hb
    top, bot = seam - lip + 2, seam + 25
    def plate(x, y0, cut):
        y1 = bot
        head = (f'M{f(x - pw + k)} {f(y0)}H{f(x + pw - k)}Q{f(x + pw)} {f(y0)} {f(x + pw)} {f(y0 + k)}' if cut
                else f'M{f(x - pw)} {f(y0)}H{f(x + pw)}')
        tail = f'V{f(y0 + k)}Q{f(x - pw)} {f(y0)} {f(x - pw + k)} {f(y0)}Z' if cut else 'Z'
        return (head + f'V{f(y1 - 10)}Q{f(x + pw)} {f(y1 - 3)} {f(x)} {f(y1)}'
                f'Q{f(x - pw)} {f(y1 - 3)} {f(x - pw)} {f(y1 - 10)}' + tail)
    def layers(d, shadow=True):
        return ((f'<path d="{d}" fill="{K["p700"]}" transform="translate(-3 2.5)"/>' if shadow else '')  # light from the right
                + f'<path d="{d}" fill="{K["s600"]}" transform="translate(-2.4 0)"/>'   # the plate's left edge
                f'<path d="{d}" fill="{K["s400"]}"/>')
    if state == 'closed':
        out.append(layers(plate(cx, top, True)))
    else:
        out.append(layers(plate(cx, seam, False)))
        if phi < 90:    # the top half on the lifted rim's front face
            loc = [(W / 2 - pw + k, Hb + lip - 2), (W / 2 + pw - k, Hb + lip - 2), (W / 2 + pw, Hb + lip - 2 - k),
                   (W / 2 + pw, Hb), (W / 2 - pw, Hb), (W / 2 - pw, Hb + lip - 2 - k)]
            pts = [P(X, *reversed(turn(0, Y))) for X, Y in loc]
            d = 'M' + 'L'.join(f'{f(x)} {f(y)}' for x, y in pts) + 'Z'
            out.append(layers(d, shadow=False))           # over the gap: nothing to cast on
    ky = seam + 5
    out.append(f'<circle cx="{f(cx)}" cy="{f(ky)}" r="3.3" fill="{K["p800"]}"/>'
               f'<path d="M{f(cx - 1.5)} {f(ky + 1)}H{f(cx + 1.5)}L{f(cx + 2.2)} {f(ky + 8)}H{f(cx - 2.2)}Z" fill="{K["p800"]}"/>')
    if state == 'open' and extras:
        out.append(spark(x0 + W + 10, yb - Hb - 70, .85, id_='spark-0') + spark(x0 - 4, yb - Hb - 78, .55, K['s300'], id_='spark-1'))
    if state == 'peek':
        out.append(spark(x0 + W + 8, yb - Hb - 30, .7))
    return '\n'.join(out)

svg('chest-spot', '16 58 140 102', chest('closed'))
svg('chest-peek', '14 30 150 130', chest('peek'))
svg('chest-open', '-6 0 180 170', chest('open'))

# ---------- ship: copy every SVG into the app's asset catalog (namespace Illustrations, vector data kept) ----------
# The app reads them as Image("Illustrations/<name>") through Syll/DesignSystem/Components/Illustration.swift.
if len(sys.argv) == 1:
    import json, shutil
    cat = os.path.join(ROOT, 'Syll', 'Resources', 'Assets.xcassets', 'Illustrations')
    shutil.rmtree(cat, ignore_errors=True)
    os.makedirs(cat)
    meta = {'author': 'xcode', 'version': 1}
    with open(os.path.join(cat, 'Contents.json'), 'w') as fh:
        json.dump({'info': meta, 'properties': {'provides-namespace': True}}, fh, indent=2)
    for fn in sorted(os.listdir(OUT)):
        if not fn.endswith('.svg'):
            continue
        d = os.path.join(cat, fn[:-4] + '.imageset')
        os.makedirs(d)
        shutil.copy(os.path.join(OUT, fn), d)
        with open(os.path.join(d, 'Contents.json'), 'w') as fh:
            json.dump({'images': [{'filename': fn, 'idiom': 'universal'}], 'info': meta,
                       'properties': {'preserves-vector-representation': True}}, fh, indent=2)

# ---------- motion: Lottie versions of some Spots, built from the SVGs just written (motion.py, motion/ next to them) ----------
import runpy
# RENDER: drawings motion.py redraws at in-between states (a 3D lid can't turn as a flat shape), keyed by file name.
RENDER = {'chest-open': lambda phi: chest('closed') if phi == 0 else chest('open', phi=phi, extras=False)}
runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'motion.py'), init_globals={'RENDER': RENDER}, run_name='gen')

# ship the motion too: the app plays Animations/Motion/motion-<name>.json through IllustrationMotion (rebuilt every run)
if len(sys.argv) == 1:
    anim = os.path.join(ROOT, 'Syll', 'Resources', 'Animations', 'Motion')
    shutil.rmtree(anim, ignore_errors=True)
    os.makedirs(anim)
    for fn in sorted(os.listdir(os.path.join(OUT, 'motion'))):
        if fn.endswith('.json'):
            shutil.copy(os.path.join(OUT, 'motion', fn), os.path.join(anim, 'motion-' + fn))

print('ok')
