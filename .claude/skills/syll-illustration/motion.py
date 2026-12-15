"""Builds the Lottie versions of some illustrations from the SVGs gen.py writes: same shapes, plus a one-shot motion.

The SVG stays the single source of the art; the motion lives in MOTIONS below, as offsets from the still picture,
and every part ends on its still pose, so the last frame is the SVG (checked by motion_check.sh).
gen.py runs this at the end (it also hands over RENDER, the drawings redrawn at in-between states for a flipbook).
Output: <svg_dir>/motion/<name>.json (the app and Android) and motion.js (window.SPOT_MOTION, for the mockup on file://).

Covers the SVG subset gen.py writes: path (every command, absolute or relative), rect rx, circle, ellipse, polygon,
g with transform (translate, scale, rotate) and clip-path, fill, fill-opacity, stroke, stroke-width, stroke-opacity,
stroke-linecap, stroke-linejoin, stroke-dasharray. A clip becomes a layer mask; the groups around it become null
layers, so the mask sits in the same space as in SVG. Anything else raises, so a drawing that needs more fails loudly."""
import json, math, os, random, re, sys
import xml.etree.ElementTree as ET

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
NS = '{http://www.w3.org/2000/svg}'
FPS = 60
RENDER = globals().get('RENDER', {})

# easing to the next key: cubic-bezier(x1, y1, x2, y2)
OUT_BACK = (.34, 1.56, .64, 1)   # overshoots, then lands
SOFT_BACK = (.34, 1.25, .64, 1)  # a smaller overshoot, for a part that would leave the canvas
IN_OUT = (.45, 0, .55, 1)
OUT = (.2, .8, .3, 1)
IN = (.55, 0, .9, .45)           # falling: speeds up until it lands
SINE_IN, SINE_OUT = (.12, 0, .39, 0), (.61, 1, .88, 1)  # a quarter turn seen edge-on: |cos| of a steady spin


class Part:
    """keys: [(frame, offsets, easing to the next key)], offsets from the still pose: dx, dy (pt), r (deg), s (percent,
    one number or (sx, sy)), o (percent). The last key must be {} (the still pose). pivot: (x, y) in the part's parent
    space, or 'origin' = the part's own rotate centre or translate. clip: path data in the parent space that the
    part shows through while it moves (it gets its own masked layer), e.g. to hide what is still below a container."""
    def __init__(self, keys, pivot='origin', exclude=(), clip=None):
        assert keys[-1][1] == {}, 'a motion must end on the still pose'
        self.keys, self.pivot, self.exclude, self.clip = keys, pivot, exclude, clip


def pop(t0, r=-45):
    """A spark: nothing until t0, then it pops in, turning."""
    return Part([(0, dict(s=0, r=r), OUT), (t0, dict(s=0, r=r), OUT_BACK), (t0 + 14, {}, OUT)])

def fall(t0, h=120, frames=14):
    """Drops from h above, speeding up, lands with a little settle."""
    return Part([(0, dict(dy=-h), IN), (t0, dict(dy=-h), IN), (t0 + frames, dict(dy=1.5), OUT), (t0 + frames + 5, {}, OUT)])

def rise(t0, dy, r=0, frames=18, clip=None):
    """Comes up from dy below (inside a container), overshoots once, settles."""
    return Part([(0, dict(dy=dy, r=r), OUT), (t0, dict(dy=dy, r=r), OUT_BACK), (t0 + frames, {}, OUT)], clip=clip)

CHEST_TOP = 'M-20 -20H200V154H52L26 139H-20Z'   # everything above the chest's bottom edge

def ease_value(e, u):
    """cubic-bezier(e) at time u in [0, 1], for flipbook steps."""
    x1, y1, x2, y2 = e
    bez = lambda t, a, b: 3 * (1 - t) ** 2 * t * a + 3 * (1 - t) * t ** 2 * b + t ** 3
    lo, hi = 0.0, 1.0
    for _ in range(40):
        mid = (lo + hi) / 2
        lo, hi = (mid, hi) if bez(mid, x1, x2) < u else (lo, mid)
    return bez((lo + hi) / 2, y1, y2)

def flip(start, end, a, b, e, step=2):
    """Flipbook keys from state a to b between two frames, one drawing every `step` frames (30 fps at 60)."""
    return [(t, round(a + (b - a) * ease_value(e, (t - start) / (end - start)), 1)) for t in range(start, end, step)]


# use: where it plays (shown by design/illustrations/motion.html). Durations: about 0.9 s at 60 fps for a Spot; a reward Scene may take up to 1.4 s. Plays once, never loops.
MOTIONS = {
    # 1.8 new words: the box squashes, a word card shoots up out of it, overshoots and settles; the sparks pop.
    'box-card-spot': dict(use='1.8 Mở đầu phần Từ mới · 136pt', frames=54, whole=Part([(0, {}, IN_OUT), (8, dict(s=(104, 94)), OUT_BACK), (20, {}, IN_OUT)],
                                                pivot=(78, 136), exclude=('spark-0', 'spark-1')), parts={
        'card': Part([(0, dict(dy=64, r=-14), IN_OUT), (8, dict(dy=64, r=-14), OUT), (24, dict(dy=-2, r=3), IN_OUT), (36, {}, OUT)]),
        'spark-0': pop(22), 'spark-1': pop(28)}),
    # 1.2 review: the cards lie square, then fan out round the ring one after the other, as when leafing through them.
    'ringcards-spot': dict(use='1.2 Mở đầu phần Ôn · 136pt', frames=54, parts={
        'card-1': Part([(0, dict(r=-17), OUT), (4, dict(r=-17), SOFT_BACK), (26, {}, OUT)]),
        'card-0': Part([(0, dict(r=-34), OUT), (10, dict(r=-34), SOFT_BACK), (34, {}, OUT)])}),
    # 1.9 new meanings: the new card is drawn out from behind the known one, up and to the right; the known card
    # gives a little as it goes; the spark pops at its corner.
    'newmeaning-spot': dict(use='1.9 Mở đầu phần Nghĩa mới · 136pt', frames=54, parts={
        'new-card': Part([(0, dict(dx=-34, dy=40, r=-15), OUT), (6, dict(dx=-34, dy=40, r=-15), OUT), (28, dict(dx=2, dy=-3, r=2), IN_OUT), (38, {}, OUT)]),
        'known-card': Part([(0, {}, OUT), (8, {}, OUT), (16, dict(r=-2, dy=2), IN_OUT), (30, {}, OUT)]),
        'spark-0': pop(30)}),
    # C1 all learned: the lid hangs open above the jar, the letter cubes drop in one after another, bottom layer
    # first, the lid comes down and closes it, the sparks pop.
    'jar': dict(use='9.2 Đã học hết từ mới (C1) · Scene', frames=84, parts={
        **{f'cube-{i}': fall(2 + 4 * i) for i in range(9)},
        'lid': Part([(0, dict(dx=20, dy=-1, r=13), IN_OUT), (46, dict(dx=20, dy=-1, r=13), IN_OUT),
                     (58, dict(dy=1.5), OUT), (64, {}, OUT)], pivot=(70, 20)),
        'spark-0': pop(62), 'spark-1': pop(68)}),
    # 6.7a Premium redeemed: the closed chest gathers itself, the lid flies open (redrawn at each angle: it turns in
    # 3D), the three word cards spring up out of it one after another, the sparks pop.
    'chest-open': dict(use='6.7a Đã đổi mã Premium · 170pt cao', frames=72,
        whole=Part([(0, {}, IN_OUT), (8, dict(s=(104, 95)), OUT_BACK), (18, {}, IN_OUT)], pivot=(75, 154),
                   exclude=('spark-0', 'spark-1')),
        flipbook=[(0, 0)] + flip(10, 26, 0, 112, OUT_BACK), flip_until=26, parts={
        'card-0': rise(26, 40, r=8, clip=CHEST_TOP), 'card-1': rise(30, 44, clip=CHEST_TOP), 'card-2': rise(34, 40, r=-8, clip=CHEST_TOP),
        'spark-0': pop(48), 'spark-1': pop(54)}),
    # O1 check your email: the sealed envelope flies in from the lower left along its slant, growing as it comes
    # (it can't fade: it holds a clip), overshoots a hair and settles; its speed lines trail in behind it.
    'envelope-fly': dict(use='0.4 Kiểm tra email (O1) · Scene', frames=54, parts={
        'envelope': Part([(0, dict(dx=-24, dy=8, r=-8, s=55), OUT), (22, dict(dx=3, dy=-1, r=1), IN_OUT), (34, {}, OUT)]),
        'trail': Part([(0, dict(dx=-30, o=0), OUT), (8, dict(dx=-30, o=0), OUT), (30, {}, OUT)], pivot=(15, 94))}),
}


# ---------- values ----------
def static(v):
    return {'a': 0, 'k': v}

def animated(keys):
    """keys: [(frame, value list, easing)]; one value for every key → static."""
    if all(k[1] == keys[0][1] for k in keys):
        return static(keys[0][1])
    out = []
    for n, (t, v, e) in enumerate(keys):
        k = {'t': t, 's': v}
        if n < len(keys) - 1:
            k['o'] = {'x': [e[0]] * len(v), 'y': [e[1]] * len(v)}
            k['i'] = {'x': [e[2]] * len(v), 'y': [e[3]] * len(v)}
        out.append(k)
    return {'a': 1, 'k': out}

def color(hexv):
    hexv = hexv.lstrip('#')
    if len(hexv) == 3:
        hexv = ''.join(c * 2 for c in hexv)
    return [round(int(hexv[i:i + 2], 16) / 255, 4) for i in (0, 2, 4)] + [1]

def tr(p=(0, 0), a=(0, 0), s=(100, 100), r=0, o=100):
    val = lambda v: v if isinstance(v, dict) else static(list(v) if isinstance(v, tuple) else v)
    return {'ty': 'tr', 'p': val(p), 'a': val(a), 's': val(s), 'r': val(r), 'o': val(o), 'sk': static(0), 'sa': static(0)}

def group(items, transform=None, name='g'):
    return {'ty': 'gr', 'nm': name, 'it': items + [transform or tr()]}


# ---------- geometry ----------
NUM = re.compile(r'[A-Za-z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?')
ARGS = dict(M=2, L=2, H=1, V=1, C=6, S=4, Q=4, T=2, A=7, Z=0)

def arc_beziers(x1, y1, rx, ry, phi, fa, fs, x2, y2):
    """SVG endpoint arc → cubic segments [(c1, c2, end)] (SVG spec F.6.5, split into ≤ 90° pieces)."""
    if rx == 0 or ry == 0 or (x1, y1) == (x2, y2):
        return [((x1, y1), (x2, y2), (x2, y2))]
    cp, sp = math.cos(math.radians(phi)), math.sin(math.radians(phi))
    dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
    x1p, y1p = cp * dx + sp * dy, -sp * dx + cp * dy
    rx, ry = abs(rx), abs(ry)
    lam = x1p ** 2 / rx ** 2 + y1p ** 2 / ry ** 2
    if lam > 1:
        rx, ry = rx * math.sqrt(lam), ry * math.sqrt(lam)
    num = rx ** 2 * ry ** 2 - rx ** 2 * y1p ** 2 - ry ** 2 * x1p ** 2
    co = math.sqrt(max(0, num / (rx ** 2 * y1p ** 2 + ry ** 2 * x1p ** 2))) * (-1 if fa == fs else 1)
    cxp, cyp = co * rx * y1p / ry, -co * ry * x1p / rx
    cx, cy = cp * cxp - sp * cyp + (x1 + x2) / 2, sp * cxp + cp * cyp + (y1 + y2) / 2
    ang = lambda ux, uy, vx, vy: math.atan2(ux * vy - uy * vx, ux * vx + uy * vy)
    t1 = ang(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry)
    dt = ang((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry)
    if not fs and dt > 0: dt -= 2 * math.pi
    if fs and dt < 0: dt += 2 * math.pi
    n = max(1, math.ceil(abs(dt) / (math.pi / 2) - 1e-9))
    step = dt / n
    k = 4 / 3 * math.tan(step / 4)
    pt = lambda t: (cx + rx * math.cos(t) * cp - ry * math.sin(t) * sp, cy + rx * math.cos(t) * sp + ry * math.sin(t) * cp)
    der = lambda t: (-rx * math.sin(t) * cp - ry * math.cos(t) * sp, -rx * math.sin(t) * sp + ry * math.cos(t) * cp)
    segs = []
    for j in range(n):
        a0, a1 = t1 + j * step, t1 + (j + 1) * step
        p0, p1, d0, d1 = pt(a0), pt(a1), der(a0), der(a1)
        segs.append(((p0[0] + k * d0[0], p0[1] + k * d0[1]), (p1[0] - k * d1[0], p1[1] - k * d1[1]), p1))
    return segs

def subpaths(d):
    """Path data → [{'v', 'i', 'o', 'c'}] with Lottie's relative tangents."""
    toks, i = NUM.findall(d), 0
    subs, cur, cmd = [], None, None
    pos = start = (0.0, 0.0)
    last_c = last_q = None                       # reflection points for S and T
    def cubic(c1, c2, end):
        nonlocal pos
        cur['o'][-1] = [c1[0] - pos[0], c1[1] - pos[1]]
        cur['v'].append(list(end)); cur['i'].append([c2[0] - end[0], c2[1] - end[1]]); cur['o'].append([0, 0]); pos = tuple(end)
    def line(end):
        nonlocal pos
        cur['v'].append(list(end)); cur['i'].append([0, 0]); cur['o'].append([0, 0]); pos = tuple(end)
    while i < len(toks):
        if toks[i].isalpha():
            cmd = toks[i]; i += 1
        C = cmd.upper()
        if C not in ARGS:
            raise ValueError(f'path command {cmd} not supported by motion.py')
        if C == 'Z':
            cur['c'] = True; pos = start; cur = None; last_c = last_q = None
            continue
        a = [float(x) for x in toks[i:i + ARGS[C]]]; i += ARGS[C]
        rel = cmd.islower()
        ox, oy = pos if rel else (0, 0)
        P = lambda x, y: (x + ox, y + oy)
        if cur is None and C != 'M':           # drawing on after Z starts a new subpath at the same point
            cur = {'v': [list(pos)], 'i': [[0, 0]], 'o': [[0, 0]], 'c': False}; subs.append(cur); start = pos
        nc = nq = None
        if C == 'M':
            pos = start = P(*a); cur = {'v': [list(pos)], 'i': [[0, 0]], 'o': [[0, 0]], 'c': False}; subs.append(cur)
            cmd = 'l' if rel else 'L'
        elif C == 'L':
            line(P(*a))
        elif C == 'H':
            line((a[0] + ox, pos[1]))
        elif C == 'V':
            line((pos[0], a[0] + oy))
        elif C in 'CS':
            if C == 'C':
                c1, c2, end = P(a[0], a[1]), P(a[2], a[3]), P(a[4], a[5])
            else:
                c1 = (2 * pos[0] - last_c[0], 2 * pos[1] - last_c[1]) if last_c else pos
                c2, end = P(a[0], a[1]), P(a[2], a[3])
            cubic(c1, c2, end); nc = c2
        elif C in 'QT':
            if C == 'Q':
                q, end = P(a[0], a[1]), P(a[2], a[3])
            else:
                q = (2 * pos[0] - last_q[0], 2 * pos[1] - last_q[1]) if last_q else pos
                end = P(a[0], a[1])
            p0 = pos
            cubic((p0[0] + 2 / 3 * (q[0] - p0[0]), p0[1] + 2 / 3 * (q[1] - p0[1])), (end[0] + 2 / 3 * (q[0] - end[0]), end[1] + 2 / 3 * (q[1] - end[1])), end)
            nq = q
        elif C == 'A':
            end = P(a[5], a[6])
            for c1, c2, e in arc_beziers(pos[0], pos[1], a[0], a[1], a[2], int(a[3]), int(a[4]), *end):
                cubic(c1, c2, e)
        last_c, last_q = nc, nq
    for s in subs:
        # closed with the last point on the first: merge them, keeping the closing curve's in-tangent
        if s['c'] and len(s['v']) > 1 and all(abs(a - b) < 1e-6 for a, b in zip(s['v'][0], s['v'][-1])):
            s['i'][0] = s['i'].pop(); s['v'].pop(); s['o'].pop()
    return subs

def ellipse_d(cx, cy, rx, ry):
    return (f'M{cx + rx} {cy}A{rx} {ry} 0 0 1 {cx} {cy + ry}A{rx} {ry} 0 0 1 {cx - rx} {cy}'
            f'A{rx} {ry} 0 0 1 {cx} {cy - ry}A{rx} {ry} 0 0 1 {cx + rx} {cy}Z')

def rect_d(x, y, w, h, r):
    r = min(r, w / 2, h / 2)
    if not r:
        return f'M{x} {y}H{x + w}V{y + h}H{x}Z'
    return (f'M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}'
            f'H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z')

def shape_d(el):
    """Path data of a basic shape (for clip paths and anything that isn't a plain rect)."""
    tag = el.tag.replace(NS, '')
    num = lambda k: float(el.get(k, 0))
    if tag == 'path':
        return el.get('d')
    if tag == 'rect':
        return rect_d(num('x'), num('y'), num('width'), num('height'), num('rx') or num('ry'))
    if tag == 'circle':
        return ellipse_d(num('cx'), num('cy'), num('r'), num('r'))
    if tag == 'ellipse':
        return ellipse_d(num('cx'), num('cy'), num('rx'), num('ry'))
    if tag == 'polygon':
        pts = [float(v) for v in re.split(r'[\s,]+', el.get('points').strip())]
        return 'M' + 'L'.join(f'{pts[k]} {pts[k + 1]}' for k in range(0, len(pts), 2)) + 'Z'
    raise ValueError(f'<{tag}> not supported by motion.py')

def transforms(tf):
    """SVG transform list → [(kind, numbers)] in document order."""
    return [(n, [float(x) for x in re.split(r'[\s,]+', a.strip())]) for n, a in re.findall(r'(\w+)\(([^)]*)\)', tf or '')]

def transform_tr(kind, a):
    if kind == 'translate':
        return dict(p=(a[0], a[1] if len(a) > 1 else 0))
    if kind == 'scale':
        return dict(s=(a[0] * 100, (a[1] if len(a) > 1 else a[0]) * 100))
    if kind == 'rotate':
        c = (a[1], a[2]) if len(a) == 3 else (0, 0)
        return dict(p=c, a=c, r=a[0])
    raise ValueError(f'transform {kind} not supported by motion.py')

def origin(el):
    """The point a part turns about: its own rotate centre, else its translate (looks into a wrapper too)."""
    for e in [el] + list(el):
        for kind, a in transforms(e.get('transform')):
            if kind == 'rotate' and len(a) == 3:
                return a[1], a[2]
            if kind == 'translate':
                return a[0], a[1] if len(a) > 1 else 0
    raise ValueError(f'{el.get("id")}: no rotate or translate to take the pivot from; give one')


# ---------- SVG → shape items ----------
STYLE = ('fill', 'fill-opacity', 'stroke', 'stroke-width', 'stroke-opacity', 'stroke-linecap', 'stroke-linejoin', 'stroke-dasharray')

def paint(st):
    items = []
    if st.get('stroke', 'none') != 'none':
        stroke = {'ty': 'st', 'c': static(color(st['stroke'])), 'o': static(float(st.get('stroke-opacity', 1)) * 100),
                  'w': static(float(st.get('stroke-width', 1))),
                  'lc': {'butt': 1, 'round': 2, 'square': 3}[st.get('stroke-linecap', 'butt')],
                  'lj': {'miter': 1, 'round': 2, 'bevel': 3}[st.get('stroke-linejoin', 'miter')], 'ml': 4}
        if st.get('stroke-dasharray', 'none') != 'none':
            dash = [float(v) for v in re.split(r'[\s,]+', st['stroke-dasharray'].strip())]
            dash = dash * 2 if len(dash) % 2 else dash
            stroke['d'] = [{'n': 'd' if k % 2 == 0 else 'g', 'nm': 'd', 'v': static(v)} for k, v in enumerate(dash)] + \
                          [{'n': 'o', 'nm': 'o', 'v': static(0)}]
        items.append(stroke)
    fill = st.get('fill', '#000000')
    if fill != 'none':
        items.append({'ty': 'fl', 'c': static(color(fill)), 'o': static(float(st.get('fill-opacity', 1)) * 100), 'r': 1})
    return items   # Lottie draws the first item on top: the stroke over the fill, as in SVG

def moving(part, pivot):
    """A part's animated transform: offsets about the pivot, identity on the last key."""
    px, py = pivot
    track = lambda fn: animated([(t, fn(o), e) for t, o, e in part.keys])
    sc = lambda o: (lambda v: list(v) if isinstance(v, tuple) else [v, v])(o.get('s', 100))
    return tr(p=track(lambda o: [px + o.get('dx', 0), py + o.get('dy', 0)]), a=(px, py),
              s=track(sc), r=track(lambda o: [o.get('r', 0)]), o=track(lambda o: [o.get('o', 100)]))

def pivot_of(part, el):
    return origin(el) if part.pivot == 'origin' else part.pivot

def has_clip(el):
    return any(e.get('clip-path') for e in el.iter())

def items_of(el, parts, inherited=None):
    """One SVG element (with no clip inside) → shape items. Lottie lists the topmost first, so children go in reverse."""
    st = dict(inherited or {}); st.update({k: v for k, v in el.attrib.items() if k in STYLE})
    tag = el.tag.replace(NS, '')
    num = lambda k: float(el.get(k, 0))
    if tag in ('defs', 'clipPath'):
        return []
    if tag == 'g':
        items = [group([it for c in reversed(list(el)) for it in items_of(c, parts, st)], name=el.get('id') or 'g')]
    elif tag == 'rect':
        x, y, w, h = num('x'), num('y'), num('width'), num('height')
        items = [group([{'ty': 'rc', 'p': static([x + w / 2, y + h / 2]), 's': static([w, h]), 'r': static(num('rx')), 'd': 1}]
                       + paint(st), name='rect')]
    else:
        shapes = [{'ty': 'sh', 'ks': static(s)} for s in subpaths(shape_d(el))]
        items = [group(shapes + paint(st), name=tag)]
    for kind, a in reversed(transforms(el.get('transform'))):
        items = [group(items, tr(**transform_tr(kind, a)))]
    pid = el.get('id')
    if pid in parts:
        items = [group(items, moving(parts[pid], pivot_of(parts[pid], el)), pid)]
    return items


# ---------- layers ----------
def to3d(v, z):
    """A layer's position, anchor and scale have three values; a shape group's have two."""
    if not isinstance(v, dict):
        return static(list(v) + [z])
    if not v['a']:
        return static(list(v['k']) + [z])
    keys = []
    for k in v['k']:
        k = dict(k, s=k['s'] + [z])
        for side in ('o', 'i'):
            if side in k:
                k[side] = {ax: e + e[:1] for ax, e in k[side].items()}
        keys.append(k)
    return {'a': 1, 'k': keys}

def null_ks(p=(0, 0), a=(0, 0), s=(100, 100), r=0):
    return {'o': static(100), 'r': r if isinstance(r, dict) else static(r), 'p': to3d(p, 0), 'a': to3d(a, 0), 's': to3d(s, 100)}

class Builder:
    """Collects layers bottom to top. Runs of plain shapes share a shape layer; a clipped group gets its own masked
    layer, and the groups around it become null layers, so the mask moves with them as the clip does in SVG."""
    def __init__(self, frames, parts, clips):
        self.frames, self.parts, self.clips = frames, parts, clips
        self.layers, self.run, self.window = [], None, (0, frames)

    def layer(self, name, parent, shapes=None, ks=None, mask=None):
        ip, op = self.window if shapes is not None else (0, self.frames)
        L = {'ddd': 0, 'ind': len(self.layers) + 1, 'ty': 4 if shapes is not None else 3, 'nm': name, 'sr': 1,
             'ks': ks or null_ks(), 'ao': 0, 'ip': ip, 'op': op, 'st': 0, 'bm': 0}
        if shapes is not None:
            L['shapes'] = shapes
        if parent:
            L['parent'] = parent
        if mask:
            L['hasMask'] = True
            L['masksProperties'] = [{'inv': False, 'mode': 'a', 'pt': static(subpaths(mask)[0]), 'o': static(100),
                                     'x': static(0), 'nm': 'clip'}]
        self.layers.append(L)
        return L['ind']

    def flush(self):
        if self.run and self.run[1]:
            parent, items = self.run
            self.layer(f'shapes {len(self.layers) + 1}', parent, items[::-1])
        self.run = None

    def shapes(self, parent, items):
        if not self.run or self.run[0] != parent:
            self.flush(); self.run = (parent, [])
        self.run[1].extend(items[::-1])          # kept bottom to top here, reversed when the layer is made

    def emit(self, el, parent, inherited=None):
        if el.tag in (NS + 'defs', NS + 'clipPath'):
            return
        own = self.parts.get(el.get('id'))
        if not has_clip(el) and own and own.clip:
            self.flush()
            self.layer(el.get('id'), parent, items_of(el, self.parts, inherited), mask=own.clip)
            return
        if not has_clip(el):
            self.shapes(parent, items_of(el, self.parts, inherited))
            return
        assert el.tag == NS + 'g', 'only a <g> may carry a clip-path in motion.py'
        st = dict(inherited or {}); st.update({k: v for k, v in el.attrib.items() if k in STYLE})
        pid, clip = el.get('id'), el.get('clip-path')
        part = self.parts.get(pid)
        self.flush()
        if part and not clip:                    # a moving group with a clip inside: the whole group moves
            mv = moving(part, pivot_of(part, el))
            assert not mv['o']['a'], f'{pid}: a group with a clip inside cannot fade (null layers pass no opacity on)'
            parent = self.layer(pid, parent, ks=null_ks(p=mv['p'], a=mv['a']['k'], s=mv['s'], r=mv['r']))
        for kind, a in transforms(el.get('transform')):
            t = transform_tr(kind, a)
            parent = self.layer(kind, parent, ks=null_ks(**t))
        if clip:
            assert not any(e.get('clip-path') for c in el for e in c.iter()), 'a clip inside a clip needs a precomp'
            cid = re.search(r'#([\w-]+)', clip).group(1)
            items = [it for c in reversed(list(el)) for it in items_of(c, self.parts, st)]
            if part:                             # a clipped part moves inside its clip (a card rising out of a box)
                items = [group(items, moving(part, pivot_of(part, el)), pid)]
            self.layer(pid or 'clipped', parent, items, mask=self.clips[cid])
        else:
            for c in el:
                self.emit(c, parent, st)
            self.flush()

def parse(svg_text):
    root = ET.fromstring(svg_text)
    clips = {c.get('id'): shape_d(c[0]) for c in root.iter(NS + 'clipPath')}
    return root, clips

def shared_block(pages):
    """The longest run of elements that every page draws, in a row: ([where it starts on each page], its length)."""
    first = pages[0]
    for n in range(len(first), 0, -1):
        for i in range(len(first) - n + 1):
            block = first[i:i + n]
            starts = [next((j for j in range(len(p) - n + 1) if p[j:j + n] == block), None) for p in pages]
            if None not in starts:
                return starts, n
    return [0] * len(pages), 0

def build_one(svg_path, spec, name=None):
    name = name or os.path.basename(svg_path)[:-4]
    root, clips = parse(open(svg_path).read())
    vb = root.get('viewBox')
    vx, vy, vw, vh = (float(v) for v in vb.split())
    frames, parts, whole = spec['frames'], spec['parts'], spec.get('whole')
    missing = set(parts) - {e.get('id') for e in root.iter()}
    assert not missing, f'{name}: no element with id {missing} (gen.py must set it)'

    b = Builder(frames, parts, clips)
    top = b.layer('viewBox', None, ks=null_ks(p=(-vx, -vy)))
    base = top
    if whole:
        mv = moving(whole, whole.pivot)
        base = b.layer('whole', top, ks=null_ks(p=mv['p'], a=whole.pivot, s=mv['s'], r=mv['r']))

    def draw(els):
        for e in els:
            b.emit(e, top if whole and e.get('id') in whole.exclude else base)
        b.flush()

    # flipbook: the drawing redrawn at in-between states (RENDER from gen.py), each held until the next one
    book = spec.get('flipbook')
    if book:
        render = RENDER[name]
        stops = book + [(spec['flip_until'], None)]
        pages = []
        for (t0, state), (t1, _) in zip(stops, stops[1:]):
            r_, c_ = parse(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}">{render(state)}</svg>')
            b.clips.update(c_)
            els = [e for e in r_ if e.tag != NS + 'defs']
            if pages and [ET.tostring(e) for e in els] == [ET.tostring(e) for e in pages[-1][1]]:
                pages[-1] = ((pages[-1][0][0], t1), pages[-1][1])     # the same drawing again: hold the last page
            else:
                pages.append(((t0, t1), els))
        # What every page draws alike (the chest's body) is drawn once for the whole flipbook, between the pages'
        # own parts below and above it: the same layers in the same order, so every frame is unchanged.
        lo, n = shared_block([[ET.tostring(e) for e in els] for _, els in pages])
        for (window, els), start in zip(pages, lo):
            b.window = window
            draw(els[:start] if n else els)
        if n:
            b.window = (pages[0][0][0], spec['flip_until'])
            draw(pages[0][1][lo[0]:lo[0] + n])
            for (window, els), start in zip(pages, lo):
                b.window = window
                draw(els[start + n:])
        b.window = (spec['flip_until'], frames)
    draw([e for e in root if e.tag != NS + 'defs'])
    return {'v': '5.7.4', 'fr': FPS, 'ip': 0, 'op': frames, 'w': round(vw), 'h': round(vh), 'nm': name, 'ddd': 0,
            'assets': [], 'layers': b.layers[::-1]}

def rounded(v, nd=2):
    """Two decimals are a hundredth of a point: plenty, and the files shrink by half. Easing handles (o, i) keep four:
    they are ratios, and 0.005 off there changes a speed by a few percent at the key."""
    if isinstance(v, float):
        r = round(v, nd)
        return int(r) if r == int(r) else r
    if isinstance(v, list):
        return [rounded(x, nd) for x in v]
    if isinstance(v, dict):
        return {k: rounded(x, 4 if k in ('o', 'i') else nd) for k, x in v.items()}
    return v

# ---------- generated motion, with no SVG behind it ----------
# Confetti in the ramps' colours (Colors.swift; no Grape, which is Premium's): (face, darker edge, weight).
CONFETTI_COLORS = [('#FFC81F', '#E09A00', 3), ('#FFD84A', '#E09A00', 2), ('#FF7559', '#E5432A', 3), ('#FF9883', '#FF5A3C', 1),
                   ('#3E68DB', '#28449E', 2), ('#6A8DE6', '#3053C2', 2), ('#45D17E', '#1FA857', 3)]

def confetti(launch, w=390, h=844, n=80, seed=7, name='confetti'):
    """A full portrait screen of confetti that is gone below the bottom edge at the end, so it can loop. Seeded, so
    every build writes the same file. `launch(rnd)` gives each piece's start: (t0, x0, y0, vx0, vy0, vt, tau), speeds
    in pt a frame. Paper in air: gravity and drag, which on each axis give v(t) = v_end + (v0 - v_end) e^(-t/tau)
    (v_end = 0 across, the falling speed vt down): the speed only ever eases towards where it is going, never dips
    and picks up again. On top, the sway of falling paper, growing as the shot's speed dies; and it flips and spins.
    Keys sit close where the curve bends, each segment matching the position and the speed at both ends (hermite)."""
    rnd = random.Random(seed)
    lin = (0, 0, 1, 1)
    def key_list(keys):
        out = []
        for k, (t, v, e) in enumerate(keys):
            kf = {'t': round(t, 2), 's': v if isinstance(v, list) else [v]}
            if k < len(keys) - 1:
                d = len(kf['s'])
                kf['o'] = {'x': [e[0]] * d, 'y': [e[1]] * d}
                kf['i'] = {'x': [e[2]] * d, 'y': [e[3]] * d}
            out.append(kf)
        return {'a': 1, 'k': out}
    def hermite(times, at, speed, t0):
        """Keys through at(t), each segment's handles set from speed(t) at both ends (at the key times as written)."""
        times = sorted(set(round(t0 + t, 2) - t0 for t in times))
        keys = []
        for a, b in zip(times, times[1:]):
            d, dt = at(b) - at(a), b - a
            if abs(d) < 1e-6:
                keys.append((t0 + a, at(a), lin)); continue
            keys.append((t0 + a, at(a), (1 / 3, speed(a) * dt / (3 * d), 2 / 3, 1 - speed(b) * dt / (3 * d))))
        keys.append((t0 + times[-1], at(times[-1]), lin))
        return keys
    pieces, end = [], 0
    for i in range(n):
        kind = rnd.choices(['card', 'ribbon', 'dot'], [5, 3, 2])[0]
        face, edge, _ = rnd.choices(CONFETTI_COLORS, [c[2] for c in CONFETTI_COLORS])[0]
        t0, x0, y0, vx0, vy0, vt, tau = launch(rnd)
        decay = lambda t: math.exp(-t / tau)
        amp, period, phase = rnd.uniform(8, 24), rnd.uniform(44, 76), rnd.uniform(0, 2 * math.pi)
        om = 2 * math.pi / period
        grow = lambda t: (1 - decay(t)) ** 2                   # the sway takes over as the shot's speed dies
        y_at = lambda t: y0 + vt * t + (vy0 - vt) * tau * (1 - decay(t))
        vy_at = lambda t: vt + (vy0 - vt) * decay(t)
        x_at = lambda t: x0 + vx0 * tau * (1 - decay(t)) + amp * grow(t) * math.sin(om * t + phase)
        vx_at = lambda t: (vx0 * decay(t) + amp * (2 * (1 - decay(t)) * decay(t) / tau) * math.sin(om * t + phase)
                           + amp * grow(t) * om * math.cos(om * t + phase))
        # leaves the screen at the bottom: the first time past the edge on its way down
        t_out = 0.0
        while not (y_at(t_out) > h + 40 and vy_at(t_out) > 0):
            t_out += .5
        bends = [m * tau for m in (0, .3, .7, 1.2, 1.9, 2.8, 4, 5.4) if m * tau < t_out]
        # down: past ~5 tau it falls at a steady speed; across: a key every 18 frames follows the sway within ~2 pt
        ys = hermite(sorted(set(bends + [t_out])), y_at, vy_at, t0)
        xs = hermite(sorted(set(bends + [k * 18.0 for k in range(1, int(t_out / 18) + 1)] + [t_out])), x_at, vx_at, t0)
        t2 = t0 + t_out
        r0, spin = rnd.uniform(0, 360), rnd.uniform(-5, 5)    # degrees a frame
        rs = [(t0, r0, lin), (t2, r0 + spin * (t2 - t0), lin)]
        ss = [(t0, [100, 100], SINE_IN)]
        if kind != 'dot':                                   # paper flips: it narrows to its edge and back
            # Never a negative scale: lottie-ios then bakes every layer's transform at each 0.1 frame on the main thread.
            fp, t = rnd.uniform(15, 30), t0
            while t + fp < t2:
                ss.append((t + fp / 2, [0, 100], SINE_OUT)); t += fp; ss.append((t, [100, 100], SINE_IN))
        ss.append((t2, ss[-1][1], IN_OUT))
        if kind == 'card':
            cw, ch = rnd.uniform(7, 10), rnd.uniform(11, 15)
            shapes = [group([{'ty': 'rc', 'p': static([-cw / 2 + 1, 0]), 's': static([2, ch]), 'r': static(1), 'd': 1},
                             {'ty': 'fl', 'c': static(color(edge)), 'o': static(100), 'r': 1}]),
                      group([{'ty': 'rc', 'p': static([0, 0]), 's': static([cw, ch]), 'r': static(1.5), 'd': 1},
                             {'ty': 'fl', 'c': static(color(face)), 'o': static(100), 'r': 1}])]
        elif kind == 'ribbon':
            shapes = [group([{'ty': 'rc', 'p': static([0, 0]), 's': static([3.5, rnd.uniform(13, 18)]), 'r': static(1.75), 'd': 1},
                             {'ty': 'fl', 'c': static(color(face)), 'o': static(100), 'r': 1}])]
        else:
            dsz = rnd.uniform(5.5, 7.5)
            shapes = [group([{'ty': 'el', 'p': static([0, 0]), 's': static([dsz, dsz]), 'd': 1},
                             {'ty': 'fl', 'c': static(color(face)), 'o': static(100), 'r': 1}])]
        ks = {'o': static(100), 'a': static([0, 0, 0]),
              'p': {'s': True, 'x': key_list(xs), 'y': key_list(ys)},
              'r': key_list(rs), 's': key_list([(t, v + [100], e) for t, v, e in ss])}
        pieces.append({'ddd': 0, 'ind': i + 1, 'ty': 4, 'nm': f'{kind} {i}', 'sr': 1, 'ks': ks, 'ao': 0,
                       'shapes': shapes, 'ip': 0, 'op': 0, 'st': 0, 'bm': 0})
        end = max(end, t2)
    frames = math.ceil(end) + 1
    for L in pieces:
        L['op'] = frames
    return {'v': '5.7.4', 'fr': FPS, 'ip': 0, 'op': frames, 'w': w, 'h': h, 'nm': name, 'ddd': 0, 'assets': [],
            'layers': pieces}

# Paper falls at 230–360 pt/s (3.8–6 pt a frame): slow enough to watch, quick enough not to drag.
def rain_launch(rnd, w=390):
    """Shot down from just above the top edge, anywhere across it, over the first 0.4 s."""
    return (rnd.uniform(0, 24), rnd.uniform(-10, w + 10), rnd.uniform(-60, -14),
            rnd.uniform(-4, 4), rnd.uniform(8, 26), rnd.uniform(3.8, 6), rnd.uniform(9, 16))

def burst_launch(rnd, w=390, h=844):
    """Two party poppers just below the bottom corners, fired at once up and in towards the middle: the pieces rise,
    lose their speed near the top, then fall back like the rain."""
    side = rnd.choice([1, -1])                              # 1: the left popper, firing right
    vy0, tau = -rnd.uniform(24, 52), rnd.uniform(10, 22)    # how high: the top lands anywhere in the upper two thirds
    reach = rnd.uniform(.05, .62) * w                       # how far in: each popper fills its own side, a bit past the middle
    return (rnd.uniform(0, 4), (-8 if side == 1 else w + 8) + rnd.uniform(-6, 6), h + 16 + rnd.uniform(-6, 6),
            side * reach / tau, vy0, rnd.uniform(3.8, 6), tau)

GENERATED = {
    'confetti-burst': dict(use='Pháo giấy bung (bùm!): thắng cược, ghép xong một bức, kết quả Challenge · cả màn, lấp đầy',
                           make=lambda: confetti(burst_launch, n=90, seed=11, name='confetti-burst')),
    'confetti-rain': dict(use='Mưa confetti, ăn mừng kéo dài: đủ 12 bức, các dịp lớn sau này · cả màn, lấp đầy',
                          make=lambda: confetti(rain_launch, name='confetti-rain')),
}


def build(svg_dir):
    out_dir = os.path.join(svg_dir, 'motion')
    os.makedirs(out_dir, exist_ok=True)
    every = {}
    for name, spec in MOTIONS.items():
        every[name] = rounded(build_one(os.path.join(svg_dir, name + '.svg'), spec))
    for name, spec in GENERATED.items():
        every[name] = rounded(spec['make']())
    for name, data in every.items():
        with open(os.path.join(out_dir, name + '.json'), 'w') as fh:
            json.dump(data, fh, separators=(',', ':'))
    use = {n: m['use'] for n, m in {**MOTIONS, **GENERATED}.items()}
    with open(os.path.join(out_dir, 'motion.js'), 'w') as fh:
        fh.write('/* Generated by .claude/skills/syll-illustration/motion.py: never edit. */\nwindow.SPOT_MOTION = '
                 + json.dumps(every, separators=(',', ':')) + ';\n'
                 + 'window.SPOT_MOTION_USE = ' + json.dumps(use, ensure_ascii=False) + ';\n'
                 + 'window.SPOT_MOTION_GENERATED = ' + json.dumps(list(GENERATED)) + ';\n')


if __name__ == 'gen':
    build(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'design', 'illustrations'))
elif __name__ == '__main__':
    sys.exit('Run gen.py: it builds the motion at the end and hands over the in-between drawings (RENDER).')
