"""Generates Syll's illustration SVGs (DESIGN_SYSTEM §4.7, style F) into docs/illustrations/.

This file is the single source of the art: the SVGs are its output, never edit them by hand.
Objects only (no Syllie, who is composed in the app). No <text>: letters are stroked paths. Light from the right.
Usage: python3 -I .claude/skills/syll-illustration/gen.py [out_dir]   (default: docs/illustrations)
See SKILL.md next to this file for the workflow and the construction rules."""
import math, sys, os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'docs', 'illustrations')
K = dict(
    w='#FFFFFF', i50='#F7F7F9', i100='#EFEFF2', i200='#E2E2E7', i300='#C8C8D0', i400='#A3A3AE', i500='#80808C', i700='#4C4C57', i800='#34343C', i950='#131217',
    b50='#EEF3FD', b100='#DCE6FB', b200='#BACCF6', b300='#92AEEF', b400='#6A8DE6', b500='#3E68DB', b600='#3053C2', b700='#28449E', b800='#22387D',
    g50='#EAFBF1', g100='#CFF5DE', g200='#A0EABE', g300='#6BDC9A', g400='#45D17E', g500='#2BC86A', g600='#1FA857', g700='#188646', g800='#12673A',
    c50='#FFF1EE', c100='#FFDFD8', c200='#FFBFB1', c300='#FF9883', c400='#FF7559', c500='#FF5A3C', c600='#E5432A', c700='#BA3421', c800='#8C2A1D',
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

# ---------- letter cube: front, lit top, right side ----------
def cube(x, y, s, tones, ch=None, rot=0, ink=None):
    front, top, side, edge = tones
    d = s * .34
    g = [f'<path d="M{f(x)} {f(y)}L{f(x + d)} {f(y - d)}L{f(x + s + d)} {f(y - d)}L{f(x + s)} {f(y)}Z" fill="{top}"/>',
         f'<path d="M{f(x + s)} {f(y)}L{f(x + s + d)} {f(y - d)}L{f(x + s + d)} {f(y + s - d)}L{f(x + s)} {f(y + s)}Z" fill="{side}"/>',
         f'<rect x="{f(x)}" y="{f(y)}" width="{f(s)}" height="{f(s)}" fill="{front}"/>',
         # rounded-off edges: a lighter line where top meets front, a darker one where front meets side
         f'<path d="M{f(x + .8)} {f(y + .6)}H{f(x + s - .8)}" stroke="{top}" stroke-width="1.2" stroke-linecap="round"/>',
         f'<path d="M{f(x + s)} {f(y + .8)}V{f(y + s - .8)}" stroke="{edge}" stroke-width="1" stroke-linecap="round"/>']
    if ch:
        g.append(glyph(ch, x + s / 2, y + s / 2 + s * .06, s * .78, ink or K['i800'], sw=1.55))
    inner = ''.join(g)
    return f'<g transform="rotate({rot} {f(x + s / 2)} {f(y + s / 2)})">{inner}</g>' if rot else inner

SUN = (K['s300'], K['s200'], K['s500'], K['s600'])
WHITE = (K['w'], K['i100'], K['i200'], K['i300'])
CORAL = (K['c300'], K['c200'], K['c500'], K['c600'])
GREEN = (K['g300'], K['g200'], K['g500'], K['g600'])
BLUE = (K['b300'], K['b200'], K['b500'], K['b600'])

def spark(x, y, s, c=K['s400']):
    return f'<path transform="translate({f(x)} {f(y)}) scale({f(s)})" d="M0-10C.8-3.5 3.5-.8 10 0C3.5.8.8 3.5 0 10C-.8 3.5-3.5.8-10 0C-3.5-.8-.8-3.5 0-10Z" fill="{c}"/>'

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
    cubes = ''.join(cube(x, y, s, t, ch, r) for layer in layers for (x, y, t, ch, r) in layer)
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
    return '\n'.join(out)

svg('jar', '18 6 106 160', jar())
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
        out.append(f'<g clip-path="url(#inBox)"><g transform="rotate(10 {cxx + cw / 2} {cyy + ch_ / 2})">'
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
        out.append(spark(x0 + w + 28, 14, .85))
        out.append(spark(x0 + 14, 22, .55, K['s300']))
    return '\n'.join(out)

svg('box', '4 30 156 112', box())
svg('box-card-spot', '4 -2 156 144', box(card=True, spot=True))

# =====================================================================
# 3. HANDHELD MICROPHONE. Coral with its cable pulled out (no mic access);
#    Green for Speaking Practice (spot, tilted).
# =====================================================================
MIC = dict(coral=dict(lt=K['c200'], head=K['c300'], mid=K['c400'], shade=K['c500'], deep=K['c600'], dark=K['c700']),
           green=dict(lt=K['g200'], head=K['g300'], mid=K['g400'], shade=K['g500'], deep=K['g600'], dark=K['g700']))
def mic(tone, cable=False, spot=False):
    """One continuous form: the grille ball sits in a cup that flares out of the handle.
    The metal lip at the top of the cup is one closed ellipse: its back half behind the ball, its front half in front."""
    T = MIC[tone]
    cx, cy, r = 60, 42, 30                # grille ball
    ry_ = 60                              # cup rim height
    RX, RY = 27.5, 6.5                    # metal lip ellipse
    hb = 158                              # bottom of the handle
    def hw(y):                            # half-width of the body at height y
        if y <= 90:
            t = (y - ry_) / (90 - ry_)
            return 26 - 12 * (1 - math.cos(math.pi * t)) / 2
        return 14 - 6 * (y - 90) / (hb - 90)
    ys = [ry_ + i * (hb - ry_) / 60 for i in range(61)]
    left = [(cx - hw(y), y) for y in ys]
    right = [(cx + hw(y), y) for y in reversed(ys)]
    pts = lambda P: 'L'.join(f'{f(x)} {f(y)}' for x, y in P)
    out = []
    if cable:
        out.append(f'<path d="M{cx} {hb + 6}C{cx} {hb + 20} {cx + 34} {hb + 22} {cx + 52} {hb + 14}" fill="none" stroke="{K["i500"]}" stroke-width="4.5" stroke-linecap="round"/>')
        out.append(f'<path d="M{cx} {hb + 6}C{cx} {hb + 18} {cx + 32} {hb + 20} {cx + 50} {hb + 12.6}" fill="none" stroke="{K["i400"]}" stroke-width="1.6" stroke-linecap="round"/>')
        px, py = cx + 50, hb + 6
        out.append(f'<g transform="rotate(-18 {px} {py + 6})">'
                   f'<rect x="{px}" y="{py + 1}" width="10" height="10" rx="2" fill="{K["i500"]}"/>'
                   f'<rect x="{px + 8}" y="{py - 1}" width="18" height="14" rx="3.5" fill="{K["i300"]}"/>'
                   f'<rect x="{px + 8}" y="{py + 8}" width="18" height="5" rx="2.5" fill="{K["i400"]}"/>'
                   f'<path d="M{px + 12} {py + 2}V{py + 6}M{px + 16} {py + 2}V{py + 6}M{px + 20} {py + 2}V{py + 6}" stroke="{K["i200"]}" stroke-width="1.2" stroke-linecap="round"/>'
                   f'<path d="M{px + 26} {py + 3}H{px + 34}M{px + 26} {py + 9}H{px + 34}" stroke="{K["i500"]}" stroke-width="2.6" stroke-linecap="round"/></g>')
    lw = 5.5 if spot else 4.5
    # back half of the lip, behind the ball
    out.append(f'<path d="M{cx - RX} {ry_}A{RX} {RY} 0 0 1 {cx + RX} {ry_}" fill="none" stroke="{K["i400"]}" stroke-width="{lw}"/>')
    # grille ball: shadow crescent on the left, lit cap, curved mesh
    mesh = []
    sw = 2.2 if spot else 1.3
    for dy in ([-18, -6, 6] if spot else [-24, -16, -8, 0, 8, 16]):
        rr = math.sqrt(r * r - dy * dy)
        mesh.append(f'<path d="M{f(cx - rr)} {f(cy + dy)}A{f(rr)} {f(rr * .2)} 0 0 0 {f(cx + rr)} {f(cy + dy)}"/>')
    for k in ([-.55, 0, .55] if spot else [-.8, -.55, -.28, 0, .28, .55, .8]):
        mesh.append(f'<path d="M{cx} {cy - r}V{cy + r}"/>' if k == 0 else f'<path d="M{cx} {cy - r}A{f(abs(k) * r)} {r} 0 0 {1 if k > 0 else 0} {cx} {cy + r}"/>')
    out.append(f'<defs><clipPath id="head{tone}"><circle cx="{cx}" cy="{cy}" r="{r}"/></clipPath></defs>'
               f'<g clip-path="url(#head{tone})"><circle cx="{cx}" cy="{cy}" r="{r}" fill="{T["shade"]}"/>'
               f'<circle cx="{cx + 7}" cy="{cy - 6}" r="{r}" fill="{T["head"]}"/>'
               f'<circle cx="{cx + 14}" cy="{cy - 14}" r="{r * .62}" fill="{T["lt"]}" fill-opacity=".55"/>'
               f'<g fill="none" stroke="{T["dark"]}" stroke-opacity=".38" stroke-width="{sw}">{"".join(mesh)}</g></g>')
    out.append(f'<ellipse cx="{cx + 13}" cy="{cy - 17}" rx="{7 if spot else 6}" ry="{4 if spot else 3.4}" transform="rotate(-35 {cx + 13} {cy - 17})" fill="#FFFFFF" fill-opacity=".9"/>')
    # the body: cup and handle in one silhouette; its top edge is the front half of the rim
    body = f'M{pts(left)}A8 3 0 0 0 {f(cx + hw(hb))} {hb}L{pts(right)}A{f(hw(ry_))} {RY} 0 0 1 {f(cx - hw(ry_))} {ry_}Z'
    out.append(f'<path d="{body}" fill="{T["mid"]}"/>')
    # shadow side: a band down the left that keeps 40% of the width all the way, its top on the rim curve
    inner = [(cx - hw(y) * .42, y) for y in reversed(ys)]
    u = .42
    top_in = (cx - hw(ry_) * u, ry_ + RY * math.sqrt(1 - u * u))
    out.append(f'<path d="M{pts(left)}A8 3 0 0 0 {f(cx - hw(hb) * .42)} {f(hb + 3 * math.sqrt(1 - .42 ** 2))}L{pts(inner[1:])}L{f(top_in[0])} {f(top_in[1])}A{f(hw(ry_))} {RY} 0 0 1 {f(cx - hw(ry_))} {ry_}Z" fill="{T["shade"]}"/>')
    # lit shoulder of the cup on the right, and a rim light down the right edge
    sh = [(cx + hw(y) * .55, y) for y in ys[:22]]
    sh_out = [(cx + hw(y) - 2, y) for y in reversed(ys[:22])]
    out.append(f'<path d="M{pts(sh)}L{pts(sh_out)}Z" fill="{T["head"]}" fill-opacity=".55"/>')
    rl = [(cx + hw(y) - 2.6, y) for y in ys[24:58]]
    out.append(f'<path d="M{pts(rl)}" fill="none" stroke="{T["head"]}" stroke-width="2" stroke-linecap="round"/>')
    # grip rings near the bottom, following the handle's curve
    if not spot:
        for y in (138, 144, 150):
            w_ = hw(y)
            out.append(f'<path d="M{f(cx - w_ + .6)} {y}A{f(w_ - .6)} 2.6 0 0 0 {f(cx + w_ - .6)} {y}" fill="none" stroke="{T["deep"]}" stroke-width="1.3" stroke-opacity=".7"/>')
    # slide switch
    sy = 100
    out.append(f'<rect x="{cx - 3.5}" y="{sy}" width="9" height="{20 if spot else 18}" rx="4" fill="{K["i800"]}"/>')
    out.append(f'<rect x="{cx - 1.8}" y="{sy + 2}" width="5.6" height="7" rx="2.4" fill="{K["i300"]}"/>')
    out.append(f'<rect x="{cx - 1.8}" y="{sy + 2}" width="5.6" height="2.6" rx="1.3" fill="{K["i100"]}"/>')
    # front half of the lip, in front of the ball: same ellipse as the back half, so the ring is closed and has no ends
    out.append(f'<path d="M{cx - RX} {ry_}A{RX} {RY} 0 0 0 {cx + RX} {ry_}" fill="none" stroke="{K["i300"]}" stroke-width="{lw}"/>')
    out.append(f'<path d="M{f(cx - RX * .55)} {f(ry_ + RY * math.sqrt(1 - .55 ** 2) - 1.4)}A{RX} {RY} 0 0 0 {f(cx + RX * .8)} {f(ry_ + RY * math.sqrt(1 - .8 ** 2) - 1.4)}" fill="none" stroke="{K["i100"]}" stroke-width="{1.8 if spot else 1.3}" stroke-linecap="round"/>')
    # end cap
    w_ = hw(hb)
    out.append(f'<path d="M{f(cx - w_)} {hb}A{f(w_)} 3 0 0 0 {f(cx + w_)} {hb}V{hb + 3.5}A{f(w_)} 3 0 0 1 {f(cx - w_)} {hb + 3.5}Z" fill="{K["i400"]}"/>')
    return '\n'.join(out)

svg('mic-unplugged', '22 8 132 172', mic('coral', cable=True))
svg('mic-spot', '6 6 108 160', f'<g transform="rotate(22 60 90)">{mic("green", spot=True)}</g>')

# =====================================================================
# 3b. MICROPHONE v2 (handheld vocal mic, after the reference photo): bullet-shaped metal grille in Ink with a band
#     round it, a dark collar, a long gently tapered handle in the ramp colour, a darker connector end.
# =====================================================================
def mic2(tone, cable=False, spot=False):
    T = MIC[tone]
    cx = 60
    R, gt, gs, gb = 27, 40, 64, 76            # grille radius, dome centre, end of straight part, bottom
    out = []
    grille = f'M{cx - R} {gt}A{R} {R} 0 0 1 {cx + R} {gt}V{gs}Q{cx + R} {gb} {cx + R - 7} {gb + 1}H{cx - R + 7}Q{cx - R} {gb} {cx - R} {gs}Z'
    # handle: a long cylinder tapering from 18 to 13, then the connector end
    ht, hj, hb = 86, 148, 166
    hw = lambda y: 18 - 5 * (y - ht) / (hj - ht) if y <= hj else 13 - .8 * (y - hj) / (hb - hj)
    if cable:
        out.append(f'<path d="M{cx} {hb + 4}C{cx} {hb + 16} {cx + 34} {hb + 18} {cx + 52} {hb + 10}" fill="none" stroke="{K["i500"]}" stroke-width="4.5" stroke-linecap="round"/>')
        px, py = cx + 50, hb + 2
        out.append(f'<g transform="rotate(-18 {px} {py + 6})">'
                   f'<rect x="{px}" y="{py + 1}" width="10" height="10" rx="2" fill="{K["i500"]}"/>'
                   f'<rect x="{px + 8}" y="{py - 1}" width="18" height="14" rx="3.5" fill="{K["i300"]}"/>'
                   f'<rect x="{px + 8}" y="{py + 8}" width="18" height="5" rx="2.5" fill="{K["i400"]}"/>'
                   f'<path d="M{px + 26} {py + 3}H{px + 34}M{px + 26} {py + 9}H{px + 34}" stroke="{K["i500"]}" stroke-width="2.6" stroke-linecap="round"/></g>')
    # handle body (ramp colour) with its own end ellipse hidden under the connector
    def side(y0, y1, k=1.0, n=24):
        ys = [y0 + i * (y1 - y0) / n for i in range(n + 1)]
        return ys
    ys = side(ht, hj)
    L = [(cx - hw(y), y) for y in ys]; Rr = [(cx + hw(y), y) for y in reversed(ys)]
    pts = lambda P: 'L'.join(f'{f(x)} {f(y)}' for x, y in P)
    out.append(f'<path d="M{pts(L)}A{f(hw(hj))} 3.4 0 0 0 {f(cx + hw(hj))} {hj}L{pts(Rr)}Z" fill="{T["mid"]}"/>')
    # shadow side 38% on the left, a soft lit stripe right of centre (the one glint), a rim light on the right edge
    Li = [(cx - hw(y) * .38, y) for y in reversed(ys)]
    out.append(f'<path d="M{pts(L)}A{f(hw(hj))} 3.4 0 0 0 {f(cx - hw(hj) * .38)} {f(hj + 3.4 * math.sqrt(1 - .38 ** 2))}L{pts(Li)}Z" fill="{T["shade"]}"/>')
    st = [(cx + hw(y) * .3, y) for y in ys[1:-2]]; st2 = [(cx + hw(y) * .52, y) for y in reversed(ys[1:-2])]
    out.append(f'<path d="M{pts(st)}L{pts(st2)}Z" fill="{T["lt"]}" fill-opacity=".75"/>')
    out.append(f'<path d="M{pts([(cx + hw(y) - 2.2, y) for y in ys[2:-2]])}" fill="none" stroke="{T["head"]}" stroke-width="1.8" stroke-linecap="round"/>')
    # connector end: darker, separated by a seam
    w1, w2 = hw(hj), hw(hb)
    out.append(f'<path d="M{f(cx - w1)} {hj}A{f(w1)} 3.4 0 0 0 {f(cx + w1)} {hj}L{f(cx + w2)} {hb}A{f(w2)} 3.2 0 0 1 {f(cx - w2)} {hb}Z" fill="{T["deep"]}"/>')
    out.append(f'<path d="M{f(cx - w1)} {hj}A{f(w1)} 3.4 0 0 0 {f(cx - w1 * .38)} {f(hj + 3.4 * math.sqrt(1 - .38 ** 2))}L{f(cx - w2 * .38)} {f(hb + 3.2 * math.sqrt(1 - .38 ** 2))}A{f(w2)} 3.2 0 0 1 {f(cx - w2)} {hb}Z" fill="{T["dark"]}"/>')
    out.append(f'<path d="M{f(cx - w1)} {hj}A{f(w1)} 3.4 0 0 0 {f(cx + w1)} {hj}" fill="none" stroke="{T["dark"]}" stroke-width="1.6"/>')
    out.append(f'<path d="M{f(cx + w1 * .3)} {hj + 5}L{f(cx + w2 * .3)} {hb - 2}" stroke="{T["mid"]}" stroke-width="3" stroke-linecap="round"/>')
    # collar: a short dark ring between grille and handle, with a small badge
    ct, cbm = gb - 2, ht + 1
    out.append(f'<path d="M{cx - 20} {ct}H{cx + 20}V{cbm}A20 3.6 0 0 1 {cx - 20} {cbm}Z" fill="{K["i800"]}"/>')
    out.append(f'<path d="M{cx - 20} {ct}H{cx - 12}V{cbm + 3.2}A20 3.6 0 0 1 {cx - 20} {cbm}Z" fill="{K["i950"]}"/>')
    out.append(f'<path d="M{cx - 19} {ct + 3.4}A19 3 0 0 0 {cx + 19} {ct + 3.4}" fill="none" stroke="{K["i500"]}" stroke-width="1.2"/>')
    if not spot:
        out.append(f'<rect x="{cx - 6}" y="{ct + 6.5}" width="14" height="2.6" rx="1.3" fill="{K["i300"]}"/>')
    # grille: Ink metal mesh, darker down the left, lit cap at top right, fine diagonal mesh, all clipped to the bullet
    out.append(f'<defs><clipPath id="g2{tone}{int(spot)}"><path d="{grille}"/></clipPath></defs>')
    step = 6 if spot else 4
    mesh = ''.join(f'<path d="M{x} 0L{x + 120} 120"/><path d="M{x + 120} 0L{x} 120"/>' for x in range(-120, 160, step))
    out.append(f'<g clip-path="url(#g2{tone}{int(spot)})">'
               f'<path d="{grille}" fill="{K["i500"]}"/>'
               f'<path d="M{cx - R + 9} 0V{gb + 2}H0V0Z" fill="{K["i700"]}"/>'
               f'<ellipse cx="{cx + 9}" cy="{gt - 8}" rx="{R * .7}" ry="{R * .62}" fill="{K["i400"]}"/>'
               f'<g stroke="{K["i800"]}" stroke-opacity=".5" stroke-width="{1.1 if spot else .8}" fill="none">{mesh}</g>'
               f'<ellipse cx="{cx + 11}" cy="{gt - 14}" rx="{6 if spot else 5}" ry="{3.2 if spot else 2.6}" transform="rotate(-30 {cx + 11} {gt - 14})" fill="{K["i200"]}" fill-opacity=".9"/></g>')
    # metal band round the grille: a bent pill (two concentric arcs with round ends), slightly wider than the grille
    by, bt, RX, ry = 56, 4.2 if spot else 3.6, R + 1.6, 5
    out.append(f'<path d="M{cx - RX} {by}A{RX} {ry} 0 0 0 {cx + RX} {by}A{bt / 2} {bt / 2} 0 0 1 {cx + RX} {by + bt}A{RX} {ry} 0 0 1 {cx - RX} {by + bt}A{bt / 2} {bt / 2} 0 0 1 {cx - RX} {by}Z" fill="{K["i300"]}"/>')
    out.append(f'<path d="M{f(cx - RX * .6)} {f(by + ry * math.sqrt(1 - .36) + .6)}A{RX} {ry} 0 0 0 {f(cx + RX * .85)} {f(by + ry * math.sqrt(1 - .85 ** 2) + .6)}" fill="none" stroke="{K["i100"]}" stroke-width="1.2" stroke-linecap="round"/>')
    return '\n'.join(out)

svg('mic-v2-unplugged', '22 6 132 178', mic2('coral', cable=True))
svg('mic-v2-spot', '6 4 108 170', f'<g transform="rotate(22 60 90)">{mic2("green", spot=True)}</g>')

# =====================================================================
# 3c. MICROPHONE v3 (desk recording mic, after the reference photo): a pill-shaped body in the ramp colour, its upper
#     half perforated (holes squeezed and shrunk towards the edges, so the body reads round), a small LED, on an Ink
#     stand: short stem, knurled joint ring, flat round base. unplugged: its USB cable lies pulled out, LED off.
# =====================================================================
def mic3(tone, unplugged=False, spot=False):
    T = MIC[tone]
    cx, R, top, bot = 60, 27, 12, 116       # body
    out = []
    body = f'M{cx - R} {top + R}A{R} {R} 0 0 1 {cx + R} {top + R}V{bot - R}A{R} {R} 0 0 1 {cx - R} {bot - R}Z'
    # base: flat disc with a thick rim, lit top face
    by, brx, bry, bth = 158, 40, 9, 6
    if unplugged:
        out.append(f'<path d="M{cx + 30} {by + 2}C{cx + 44} {by + 4} {cx + 50} {by + 14} {cx + 62} {by + 13}" fill="none" stroke="{K["i500"]}" stroke-width="4" stroke-linecap="round"/>')
        out.append(f'<g transform="rotate(-8 {cx + 70} {by + 13})"><rect x="{cx + 60}" y="{by + 8}" width="12" height="10" rx="3" fill="{K["i500"]}"/>'
                   f'<rect x="{cx + 70}" y="{by + 9.5}" width="9" height="7" rx="2.2" fill="{K["i300"]}"/><rect x="{cx + 70}" y="{by + 13.5}" width="9" height="3" rx="1.5" fill="{K["i400"]}"/></g>')
    out.append(f'<path d="M{cx - brx} {by}V{by + bth}A{brx} {bry} 0 0 0 {cx + brx} {by + bth}V{by}Z" fill="{K["i400"]}"/>')
    out.append(f'<path d="M{cx - brx} {by}V{by + bth}A{brx} {bry} 0 0 0 {cx - brx + 16} {f(by + bth + bry * math.sqrt(1 - (24 / 40) ** 2))}V{f(by + bry * math.sqrt(1 - (24 / 40) ** 2))}A{brx} {bry} 0 0 1 {cx - brx} {by}Z" fill="{K["i500"]}"/>')
    out.append(f'<ellipse cx="{cx}" cy="{by}" rx="{brx}" ry="{bry}" fill="{K["i200"]}"/>')
    out.append(f'<path d="M{cx + 8} {by - bry + 1.6}A{brx - 3} {bry - 1.6} 0 0 1 {cx + brx - 5} {by - 1.5}" fill="none" stroke="#FFFFFF" stroke-width="{2.4 if spot else 1.8}" stroke-linecap="round"/>')
    # hub on the base
    out.append(f'<path d="M{cx - 13} {by - 4}V{by}A13 3.4 0 0 0 {cx + 13} {by}V{by - 4}Z" fill="{K["i500"]}"/><ellipse cx="{cx}" cy="{by - 4}" rx="13" ry="3.4" fill="{K["i300"]}"/>')
    # stem
    st, sb = bot - 6, by - 8
    out.append(f'<rect x="{cx - 6}" y="{st}" width="12" height="{sb - st}" fill="{K["i500"]}"/><rect x="{cx - 6}" y="{st}" width="4.5" height="{sb - st}" fill="{K["i700"]}"/>')
    out.append(f'<rect x="{cx + 2}" y="{st + 4}" width="1.8" height="{sb - st - 8}" rx=".9" fill="{K["i300"]}"/>')
    # knurled joint ring
    jt, jb = sb - 14, sb
    out.append(f'<path d="M{cx - 11} {jt}V{jb}A11 3 0 0 0 {cx + 11} {jb}V{jt}Z" fill="{K["i700"]}"/>')
    if not spot:
        for i in range(1, 11):
            u = -1 + 2 * i / 11; x = cx + 11 * u; yy = 3 * math.sqrt(1 - u * u)
            out.append(f'<path d="M{f(x)} {f(jt + yy + 1.6)}V{f(jb + yy - 1.6)}" stroke="{K["i800"] if u < -.3 else K["i500"]}" stroke-width="1.3" stroke-linecap="round"/>')
    out.append(f'<ellipse cx="{cx}" cy="{jt}" rx="11" ry="3" fill="{K["i500"]}"/>')
    # body: base colour, shadow band on the left following the pill, lit band right of centre
    out.append(f'<defs><clipPath id="b3{tone}{int(spot)}"><path d="{body}"/></clipPath></defs>')
    holes = []
    rows = range(top + 9, top + 58, 7 if spot else 5)
    cols = 8 if spot else 13
    for j, y in enumerate(rows):
        for i in range(cols + 1):
            th = -math.pi / 2 + math.pi * (i + (.5 if j % 2 else 0)) / cols
            if abs(th) > math.pi / 2 - .05:
                continue
            x = cx + (R - 1.5) * math.sin(th)
            rr = (1.9 if spot else 1.25) * (.35 + .65 * math.cos(th))
            holes.append(f'<ellipse cx="{f(x)}" cy="{y}" rx="{f(rr * (.45 + .55 * math.cos(th)))}" ry="{f(rr)}"/>')
    out.append(f'<g clip-path="url(#b3{tone}{int(spot)})">'
               f'<path d="{body}" fill="{T["mid"]}"/>'
               f'<rect x="{cx - R}" y="0" width="{R * .62}" height="200" fill="{T["shade"]}"/>'
               f'<path d="M{cx + R - 3} {top + R}V{bot - R}" stroke="{T["head"]}" stroke-width="2.4" stroke-linecap="round"/>'
               f'<g fill="{T["dark"]}" fill-opacity=".6">{"".join(holes)}</g>'
               f'<path d="M{cx - R} {bot - 10}H{cx + R}V{bot + 2}H{cx - R}Z" fill="{T["deep"]}" fill-opacity=".35"/></g>')
    # top glint on the dome
    out.append(f'<ellipse cx="{cx + 10}" cy="{top + 10}" rx="{6.5 if spot else 5.5}" ry="{3.4 if spot else 2.8}" transform="rotate(-28 {cx + 10} {top + 10})" fill="#FFFFFF" fill-opacity=".85"/>')
    # LED
    ly = top + 72
    if unplugged:
        out.append(f'<circle cx="{cx}" cy="{ly}" r="{2.6 if spot else 2.2}" fill="{K["i400"]}"/>')
    else:
        out.append(f'<circle cx="{cx}" cy="{ly}" r="{5 if spot else 4.2}" fill="#FFFFFF" fill-opacity=".35"/><circle cx="{cx}" cy="{ly}" r="{2.6 if spot else 2.2}" fill="#FFFFFF"/>')
    return '\n'.join(out)

svg('mic-v3-unplugged', '18 4 136 172', mic3('coral', unplugged=True))
svg('mic-v3-spot', '10 4 100 170', mic3('green', spot=True))

# =====================================================================
# 3d. MICROPHONE v4 (desk mic, two-tone, after the reference photo): pill body, fabric top in the ramp colour (plain,
#     no holes), white shell below, the seam curving with the body, an LED pill on the seam; side knob, an arm that
#     curves under the body into a slim pole, round base (light Ink). Spot: the body alone.
# =====================================================================
def mic4(tone, unplugged=False, spot=False):
    T = MIC[tone]
    cx, R, top, bot, seam, sry = 60, 24, 14, 108, 64, 4.5
    out = []
    body = f'M{cx - R} {top + R}A{R} {R} 0 0 1 {cx + R} {top + R}V{bot - R}A{R} {R} 0 0 1 {cx - R} {bot - R}Z'
    if not spot:
        # base
        by, brx, bry, bth = 176, 34, 7.5, 5
        if unplugged:
            out.append(f'<path d="M{cx + 26} {by + 2}C{cx + 40} {by + 4} {cx + 46} {by + 13} {cx + 58} {by + 12}" fill="none" stroke="{K["i500"]}" stroke-width="4" stroke-linecap="round"/>')
            out.append(f'<g transform="rotate(-8 {cx + 66} {by + 12})"><rect x="{cx + 56}" y="{by + 7}" width="12" height="10" rx="3" fill="{K["i500"]}"/>'
                       f'<rect x="{cx + 66}" y="{by + 8.5}" width="9" height="7" rx="2.2" fill="{K["i300"]}"/><rect x="{cx + 66}" y="{by + 12.5}" width="9" height="3" rx="1.5" fill="{K["i400"]}"/></g>')
        u = 22 / brx
        out.append(f'<path d="M{cx - brx} {by}V{by + bth}A{brx} {bry} 0 0 0 {cx + brx} {by + bth}V{by}Z" fill="{K["i300"]}"/>')
        out.append(f'<path d="M{cx - brx} {by}V{by + bth}A{brx} {bry} 0 0 0 {f(cx - brx + 12)} {f(by + bth + bry * math.sqrt(1 - (1 - 12 / brx) ** 2))}V{f(by + bry * math.sqrt(1 - (1 - 12 / brx) ** 2))}A{brx} {bry} 0 0 1 {cx - brx} {by}Z" fill="{K["i400"]}"/>')
        out.append(f'<ellipse cx="{cx}" cy="{by}" rx="{brx}" ry="{bry}" fill="{K["i100"]}"/>')
        out.append(f'<path d="M{cx + 6} {by - bry + 1.4}A{brx - 3} {bry - 1.4} 0 0 1 {cx + brx - 5} {by - 1.2}" fill="none" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round"/>')
        # pole with a joint halfway
        pt, pw = bot + 2, 4.5
        out.append(f'<rect x="{cx - pw}" y="{pt}" width="{pw * 2}" height="{by - pt}" fill="{K["i200"]}"/><rect x="{cx - pw}" y="{pt}" width="{pw * .8}" height="{by - pt}" fill="{K["i300"]}"/>')
        jy = (pt + by) / 2
        out.append(f'<path d="M{cx - pw} {jy}A{pw} 1.4 0 0 0 {cx + pw} {jy}" fill="none" stroke="{K["i400"]}" stroke-width="1.2"/>')
        out.append(f'<ellipse cx="{cx}" cy="{by}" rx="{pw + 1}" ry="1.6" fill="{K["i300"]}"/>')
    # arm: from the side knob down and under the body into the pole (behind the body)
    kx, ky = cx - R - 2, seam
    out.append(f'<path d="M{kx} {ky}V{bot - 14}Q{kx} {bot + 6} {cx} {bot + 6}" fill="none" stroke="{K["i300"]}" stroke-width="7" stroke-linecap="round"/>')
    out.append(f'<path d="M{kx - 2} {ky + 4}V{bot - 14}Q{kx - 2} {bot + 8} {cx} {bot + 8}" fill="none" stroke="{K["i400"]}" stroke-width="2"/>')
    # body
    cid = f'b4{tone}{int(spot)}'
    out.append(f'<defs><clipPath id="{cid}"><path d="{body}"/></clipPath></defs>')
    fabric = f'M{cx - R} 0H{cx + R}V{seam}A{R} {sry} 0 0 1 {cx - R} {seam}Z'
    out.append(f'<g clip-path="url(#{cid})">'
               # white shell, shadow down the left, a soft darker band at the bottom
               f'<path d="{body}" fill="{K["i50"]}"/>'
               f'<rect x="{cx - R}" y="0" width="{R * .55}" height="200" fill="{K["i200"]}"/>'
               f'<path d="M{cx - R} {bot - 12}H{cx + R}V{bot + 2}H{cx - R}Z" fill="{K["i200"]}" fill-opacity=".6"/>'
               f'<path d="M{cx + R - 2.6} {seam + 8}V{bot - R}" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round"/>'
               # fabric top: ramp colour, shadow side, lit cap
               f'<path d="{fabric}" fill="{T["deep"]}"/>'
               f'<path d="M{cx - R} 0H{cx - R + R * .55}V{f(seam + sry * math.sqrt(1 - .45 ** 2))}A{R} {sry} 0 0 1 {cx - R} {seam}Z" fill="{T["dark"]}"/>'
               f'<ellipse cx="{cx + 8}" cy="{top + 13}" rx="{R * .62}" ry="{R * .42}" fill="{T["shade"]}"/>'
               f'<ellipse cx="{cx + 11}" cy="{top + 9}" rx="{R * .32}" ry="{R * .2}" fill="{T["mid"]}"/>'
               # the seam: a fine line along the curve
               f'<path d="M{cx - R} {seam}A{R} {sry} 0 0 0 {cx + R} {seam}" fill="none" stroke="{K["i300"]}" stroke-width="1.4"/></g>')
    # LED pill across the seam
    lw_, lh_ = (9, 26) if spot else (7.5, 22)
    ly = seam - lh_ * .42 + sry
    if unplugged:
        out.append(f'<rect x="{cx - lw_ / 2}" y="{f(ly)}" width="{lw_}" height="{lh_}" rx="{lw_ / 2}" fill="{K["i300"]}"/>'
                   f'<rect x="{cx - lw_ / 2 + 1.6}" y="{f(ly + 1.6)}" width="{lw_ - 3.2}" height="{lh_ - 3.2}" rx="{lw_ / 2 - 1.6}" fill="{K["i200"]}"/>')
    else:
        out.append(f'<rect x="{cx - lw_ / 2 - 2}" y="{f(ly - 2)}" width="{lw_ + 4}" height="{lh_ + 4}" rx="{lw_ / 2 + 2}" fill="{T["lt"]}" fill-opacity=".55"/>'
                   f'<rect x="{cx - lw_ / 2}" y="{f(ly)}" width="{lw_}" height="{lh_}" rx="{lw_ / 2}" fill="{T["lt"]}"/>'
                   f'<rect x="{cx - lw_ / 2 + 2}" y="{f(ly + 2.4)}" width="{lw_ - 4}" height="{lh_ - 4.8}" rx="{lw_ / 2 - 2}" fill="#FFFFFF"/>')
    # side knob, in front of the arm
    out.append(f'<rect x="{kx - 7}" y="{ky - 6}" width="9" height="12" fill="{K["i300"]}"/>'
               f'<ellipse cx="{kx - 7}" cy="{ky}" rx="2.6" ry="6" fill="{K["i200"]}"/>'
               f'<path d="M{kx - 5} {ky - 6}V{ky + 6}M{kx - 2} {ky - 6}V{ky + 6}" stroke="{K["i400"]}" stroke-width="1"/>')
    return '\n'.join(out)

svg('mic-v4-unplugged', '14 6 140 190', mic4('coral', unplugged=True))
svg('mic-v4-spot', '22 8 76 112', mic4('green', spot=True))

# =====================================================================
# 3e. MICROPHONE v5: the v3 desk stand (short stem, knurled joint ring, flat round base) under the v4 two-tone body
#     (plain fabric top in the ramp colour, white shell, LED pill on the seam). No holes.
# =====================================================================
def mic5(tone, unplugged=False, spot=False):
    T = MIC[tone]
    cx, R, top, bot, seam, sry = 60, 27, 12, 116, 66, 5
    out = []
    body = f'M{cx - R} {top + R}A{R} {R} 0 0 1 {cx + R} {top + R}V{bot - R}A{R} {R} 0 0 1 {cx - R} {bot - R}Z'
    # ---- stand, as v3 ----
    by, brx, bry, bth = 158, 40, 9, 6
    if unplugged:
        out.append(f'<path d="M{cx + 30} {by + 2}C{cx + 44} {by + 4} {cx + 50} {by + 14} {cx + 62} {by + 13}" fill="none" stroke="{K["i500"]}" stroke-width="4" stroke-linecap="round"/>')
        out.append(f'<g transform="rotate(-8 {cx + 70} {by + 13})"><rect x="{cx + 60}" y="{by + 8}" width="12" height="10" rx="3" fill="{K["i500"]}"/>'
                   f'<rect x="{cx + 70}" y="{by + 9.5}" width="9" height="7" rx="2.2" fill="{K["i300"]}"/><rect x="{cx + 70}" y="{by + 13.5}" width="9" height="3" rx="1.5" fill="{K["i400"]}"/></g>')
    v = math.sqrt(1 - (24 / 40) ** 2)
    out.append(f'<path d="M{cx - brx} {by}V{by + bth}A{brx} {bry} 0 0 0 {cx + brx} {by + bth}V{by}Z" fill="{K["i400"]}"/>')
    out.append(f'<path d="M{cx - brx} {by}V{by + bth}A{brx} {bry} 0 0 0 {cx - brx + 16} {f(by + bth + bry * v)}V{f(by + bry * v)}A{brx} {bry} 0 0 1 {cx - brx} {by}Z" fill="{K["i500"]}"/>')
    out.append(f'<ellipse cx="{cx}" cy="{by}" rx="{brx}" ry="{bry}" fill="{K["i200"]}"/>')
    out.append(f'<path d="M{cx + 8} {by - bry + 1.6}A{brx - 3} {bry - 1.6} 0 0 1 {cx + brx - 5} {by - 1.5}" fill="none" stroke="#FFFFFF" stroke-width="{2.4 if spot else 1.8}" stroke-linecap="round"/>')
    out.append(f'<path d="M{cx - 13} {by - 4}V{by}A13 3.4 0 0 0 {cx + 13} {by}V{by - 4}Z" fill="{K["i500"]}"/><ellipse cx="{cx}" cy="{by - 4}" rx="13" ry="3.4" fill="{K["i300"]}"/>')
    st, sb = bot - 6, by - 8
    out.append(f'<rect x="{cx - 6}" y="{st}" width="12" height="{sb - st}" fill="{K["i500"]}"/><rect x="{cx - 6}" y="{st}" width="4.5" height="{sb - st}" fill="{K["i700"]}"/>')
    out.append(f'<rect x="{cx + 2}" y="{st + 4}" width="1.8" height="{sb - st - 8}" rx=".9" fill="{K["i300"]}"/>')
    jt, jb = sb - 14, sb
    out.append(f'<path d="M{cx - 11} {jt}V{jb}A11 3 0 0 0 {cx + 11} {jb}V{jt}Z" fill="{K["i700"]}"/>')
    if not spot:
        for i in range(1, 11):
            u = -1 + 2 * i / 11; x = cx + 11 * u; yy = 3 * math.sqrt(1 - u * u)
            out.append(f'<path d="M{f(x)} {f(jt + yy + 1.6)}V{f(jb + yy - 1.6)}" stroke="{K["i800"] if u < -.3 else K["i500"]}" stroke-width="1.3" stroke-linecap="round"/>')
    out.append(f'<ellipse cx="{cx}" cy="{jt}" rx="11" ry="3" fill="{K["i500"]}"/>')
    # ---- body, as v4 ----
    cid = f'b5{tone}{int(spot)}'
    out.append(f'<defs><clipPath id="{cid}"><path d="{body}"/></clipPath></defs>')
    fabric = f'M{cx - R} 0H{cx + R}V{seam}A{R} {sry} 0 0 1 {cx - R} {seam}Z'
    out.append(f'<g clip-path="url(#{cid})">'
               f'<path d="{body}" fill="{K["i50"]}"/>'
               f'<rect x="{cx - R}" y="0" width="{R * .55}" height="200" fill="{K["i200"]}"/>'
               f'<path d="M{cx - R} {bot - 12}H{cx + R}V{bot + 2}H{cx - R}Z" fill="{K["i200"]}" fill-opacity=".6"/>'
               f'<path d="M{cx + R - 2.6} {seam + 8}V{bot - R}" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round"/>'
               f'<path d="{fabric}" fill="{T["deep"]}"/>'
               f'<path d="M{cx - R} 0H{cx - R + R * .55}V{f(seam + sry * math.sqrt(1 - .45 ** 2))}A{R} {sry} 0 0 1 {cx - R} {seam}Z" fill="{T["dark"]}"/>'
               f'<ellipse cx="{cx + 8}" cy="{top + 14}" rx="{R * .62}" ry="{R * .42}" fill="{T["shade"]}"/>'
               f'<ellipse cx="{cx + 11}" cy="{top + 10}" rx="{R * .32}" ry="{R * .2}" fill="{T["mid"]}"/>'
               f'<path d="M{cx - R} {seam}A{R} {sry} 0 0 0 {cx + R} {seam}" fill="none" stroke="{K["i300"]}" stroke-width="1.4"/></g>')
    lw_, lh_ = (10, 28) if spot else (8, 24)
    ly = seam - lh_ * .42 + sry
    if unplugged:
        out.append(f'<rect x="{cx - lw_ / 2}" y="{f(ly)}" width="{lw_}" height="{lh_}" rx="{lw_ / 2}" fill="{K["i300"]}"/>'
                   f'<rect x="{cx - lw_ / 2 + 1.6}" y="{f(ly + 1.6)}" width="{lw_ - 3.2}" height="{lh_ - 3.2}" rx="{lw_ / 2 - 1.6}" fill="{K["i200"]}"/>')
    else:
        out.append(f'<rect x="{cx - lw_ / 2 - 2}" y="{f(ly - 2)}" width="{lw_ + 4}" height="{lh_ + 4}" rx="{lw_ / 2 + 2}" fill="{T["lt"]}" fill-opacity=".55"/>'
                   f'<rect x="{cx - lw_ / 2}" y="{f(ly)}" width="{lw_}" height="{lh_}" rx="{lw_ / 2}" fill="{T["lt"]}"/>'
                   f'<rect x="{cx - lw_ / 2 + 2}" y="{f(ly + 2.4)}" width="{lw_ - 4}" height="{lh_ - 4.8}" rx="{lw_ / 2 - 2}" fill="#FFFFFF"/>')
    return '\n'.join(out)

svg('mic-v5-unplugged', '18 4 136 172', mic5('coral', unplugged=True))
svg('mic-v5-spot', '14 4 92 166', mic5('green', spot=True))

print('ok')
