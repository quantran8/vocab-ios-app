---
name: syll-illustration
description: Draw, redraw or add Syll's illustrations (Spot and Scene art for empty, done, error and other moments, DESIGN_SYSTEM §4.7 style F) as SVG code in design/illustrations/. Use whenever the user asks for an illustration, a spot, a scene, a picture for an empty/done/error state, or to fix or vary an existing drawing.
---

# Syll illustrations

Syll has no illustrator: **Claude draws the final art, in code**, so every picture must be drawn carefully and inspected
before it is shown. The user can judge a drawing but cannot fix one.

## Sources of truth

| What | Where |
|---|---|
| Style rules (style F) | `design/DESIGN_SYSTEM.md` §4.7 |
| Which screen uses which object, ramp, data cases | `docs/illustration-inventory.md` |
| How the style was chosen (A…F) | `design/illustration-style.html` |
| The art (generated SVGs) and the gallery | `design/illustrations/*.svg`, `design/illustrations/index.html` |
| The generator (single source of the art) | `.claude/skills/syll-illustration/gen.py` |
| Render helper | `.claude/skills/syll-illustration/render.sh` |
| Motion (Lottie built from the SVGs), its check and viewer | `.claude/skills/syll-illustration/motion.py`, `motion_check.sh` → `design/illustrations/motion/`, viewed in `design/illustrations/motion.html` |
| The art on real screens | `design/ui-design-mockup/ui-mockup.html` (frames load `design/illustrations/*.svg` through `svgArt`) |
| What is still to draw | `design/illustrations/CHECKLIST.md` (tick an item once it is chosen and wired into the frames) |

Read §4.7 and the inventory before drawing. The SVGs are output: never edit one by hand, change `gen.py` and regenerate.

## Workflow

1. **Pin down the brief**: the object, the screen(s) (inventory id: S1…, E1…, C1…, X1…), its main ramp, Scene and/or
   Spot, and what state it shows (e.g. LED off when the mic is not allowed).
2. **Draw** a function in `gen.py` (`def thing(..., spot=False)`) that returns SVG markup, then register the files:
   `svg('thing', '<viewBox>', thing())` and `svg('thing-spot', '<viewBox>', thing(spot=True))`. The viewBox is tight
   round the object with a little air; no Syllie (not in the app either: a Scene is the object alone, §4.7), no backdrop.
3. **Generate**: `python3 -I .claude/skills/syll-illustration/gen.py`
4. **Inspect** (always, before showing anything):
   `RENDER_W=1400 RENDER_H=560 .claude/skills/syll-illustration/render.sh <scratchpad>/r.png thing thing-spot`
   then Read the PNG. Look at the large render for joins, overlaps and draw order, and at 56/40 pt for legibility.
   Go through the checklist below; fix and re-render until it passes.
5. **Gallery**: add the object to the `OBJ` list in `design/illustrations/index.html` (name, file, spot, tile colour, use).
   When the user picks a drawing and it is wired into the frames, tick it in `design/illustrations/CHECKLIST.md`.
6. **Report** what was drawn, what was checked, and anything still rough. Wait for the user's verdict.

**Variants**: when the user asks for a different take ("vẽ bản v2"), add a new function and new files (`thing-v2`,
`thing-v2-spot`) and a new gallery row next to the old one. Never overwrite a version until the user picks one
(same rule as `design/ui-design-mockup/ui-mockup.html`: new frame beside the original). When one is chosen, wire that file into
the frames and leave the others for reference unless the user asks to delete them.

## Style F in one screen (full rules in §4.7)

- Flat vector. No gradient, no blur, no black outline, no ground or backdrop shape.
- **Every object drawn by hand in a 3/4 view**, showing at least two faces. Never a front-on rectangle or circle:
  that is the material of the UI and reads as a button.
- **Light from the right**: left faces and bands darker, top and right lighter.
- **3–4 tones per material**, all from one ramp (`K` in gen.py mirrors `Colors.swift`), placed on real faces.
- **2–4 small details** per object (lid ridges, tape, label with barcode, switch, seam, LED, knurled ring…).
- **At most one glint**, only on glossy things (glass, metal). Never a repeated or decorative light stripe.
- One main ramp per picture with a small accent. Green review, Blue new/learn/connect, Sun done/reward,
  Coral error/missing, Ink for metal and accessories. Grape only for Premium.
- Objects from the world of learning words (cards, letter cubes, jars, boxes, envelopes, notebooks, mics…).
  Never math or science objects, never UI elements (✓ badge, wifi icon, progress bar, buttons).
- No interface text in pictures. Single Latin letters on cubes/cards are allowed (English content).
- **Spots**: the same object with fewer, bolder details (strokes ~1.6×). Keep the whole silhouette when a part alone
  doesn't say what it is (a desk mic's body without its stand reads as a phone).

## Construction rules (learned the hard way)

- **No global shading rule.** Shade each object where its form actually turns. A fixed diagonal split or a stripe
  on every shape looked glued-on and was rejected; plain primitives with no shading looked like default UI.
- **Cylinders**: shadow band down the left; its top and bottom follow the ellipses (`A` arcs, the y offset from
  `ry * sqrt(1 - u²)`), never a straight cut. Outline a jar as one closed silhouette with `stroke-linejoin="round"`,
  drawn after the shoulder ellipse, so no stroke end pokes out.
- **Rings and lips** round an object: one ellipse split into its back half (drawn before the object) and front half
  (drawn after). A stroke with two ends always shows sharp tips.
- **A band whose ends show** (e.g. round a mic grille): a bent pill, two concentric arcs joined by round end caps.
- **Rims and thickness** (box rim, cardboard edge): mitred polygons (four trapezoids), never strokes; adjacent
  bands share one width so corners match. A shadow band under a folded flap runs continuously round the corner.
- **Rolled edges** (lid bottom): a filled band between two arcs, flush with the sides.
- **Draw order is depth order.** Parts behind first. Something standing inside a container goes after the back and
  left rims and before the front wall and front/right rims, and is clipped above the front rim.
  A head that sits on a body is drawn after the collar that it covers.
- **One continuous form**: parts that are one object in reality must read as one (a mic body flares or joins
  smoothly; avoid a ball balanced on a stick).
- **Glyphs** are stroked paths in a group with `fill="none"`; only dots are filled. A group `fill` on open paths
  fills the letters solid.
- **No `<text>`, no filters, no masks.** clipPath ids unique within a file (include tone/spot in the id).
- **Avoid dense hole or dot patterns** (they read as trypophobia); prefer plain fabric or a two-tone split.
- Follow real references when the user gives one: match the structure (shape of parts, how they join) first,
  then simplify into style F.

## Inspection checklist

- [ ] Every join closes: no stroke ends sticking out, no gaps at corners, bands the same width round a corner.
- [ ] Nothing in front is hidden by something that should be behind it (and vice versa).
- [ ] Letters and small details are legible at 56 pt; nothing turns into a blob.
- [ ] Light comes from the right everywhere; one glint at most.
- [ ] Reads as an object, not as a UI element, at both sizes.
- [ ] Only ramp colours; main ramp matches the screen's meaning.
- [ ] Scene and Spot are the same object; the Spot is bolder and simpler.

## Motion (Lottie)

A few illustrations also play once as a Lottie animation, only where they mark something the learner just did and rarely
see (DESIGN_SYSTEM §4.7, decision 7 of `docs/illustration-inventory.md`): the three part openings, C1, Premium redeemed, O1.
The SVG stays the single source: `motion.py` (run by `gen.py` at the end) reads the generated SVG, turns its shapes into
Lottie shapes (clip-paths become layer masks) and adds the motion written in `MOTIONS`. Output:
`design/illustrations/motion/<name>.json` (for the app and Android) and `motion.js` (`window.SPOT_MOTION`, for the
mockup, which opens from disk).

- **Name the moving parts in `gen.py`** with `id`s (`card`, `spark-0`…), unique in the file; ids don't change the picture.
- **Give each entry a `use`** (screen and size): `design/illustrations/motion.html` shows it next to the player.
- **Write the motion as offsets from the still pose** (`dx`, `dy`, `r`, `s`, `o` about a pivot), never as absolute
  values. Every part ends on `{}`, so the last frame *is* the SVG. `whole=` moves the entire drawing (e.g. a squash),
  with `exclude=` for parts that don't belong to it. A part inside a clip moves inside it (a card rising out of a box);
  a part that must stay hidden behind something while it moves gets `clip=` (path data in its parent's space).
- **A part that turns in 3D** (the chest's lid) can't turn as a flat shape: `gen.py` hands `motion.py` a function in
  `RENDER` that redraws the picture at any state, and the motion's `flipbook` shows one redrawing every 2 frames
  (`flip(...)`), then the still picture from `flip_until` on. What every redrawing has alike is drawn once and a
  redrawing equal to the one before is held, so the frames don't change; what differs (the lid) costs ~20 KB a
  redrawing, so keep them few.
- **A group holding a clip becomes null layers**, which pass no opacity on: such a part can move and scale, not fade.
- **One shot, about 0.9 s at 60 fps, no loop.** Anticipation, one overshoot, then rest; sparks pop last. Nothing leaves
  the canvas: the comp is the SVG's viewBox and clips there (use `SOFT_BACK` when a big part would overshoot out).
- **Check, always** (then open `design/illustrations/motion.html` to watch it at speed and at 0.25×): `.claude/skills/syll-illustration/motion_check.sh <scratchpad> <name>…`, then Read each
  `<name>-frames.png` (draw order, nothing clipped) and look at its printed diff: the last frame against the SVG at 4×
  must be off only by antialiasing (a few hundred pixels by >8, a handful by >64).
- **Motion with no drawing behind it** (the confetti) lives in `GENERATED`: a function that writes the Lottie itself,
  seeded so every build writes the same file, in the ramps' colours (never Grape). `confetti(launch)` is real physics
  (gravity and drag: speed only eases towards where it is going), so only the launch differs: `burst_launch` (two
  poppers at the bottom corners) and `rain_launch` (shot down from above). It ships like the rest
  (`motion-confetti-burst.json`, `motion-confetti-rain.json`, played by `ConfettiBurst(style:)`); `motion_check.sh`
  draws its frames but has no SVG to compare. Keep key times and easing handles precise (they are ratios): rounding
  them makes the speed jump at the keys.
- **Never a negative scale, never skew.** lottie-ios then can't hand the layer's transform to Core Animation and bakes
  it on the main thread every 0.1 frame (the 90 confetti pieces froze the screen when they mounted). A flip is the
  width narrowing to 0 and back (`SINE_IN`/`SINE_OUT`), not 100 → −100.
- `motion.py` supports only what these drawings use and raises on anything else (relative path commands, `<text>`,
  gradients); add support there rather than working round it in the drawing.

## Using the art in the app

Running `gen.py` with no argument also copies every SVG into `Syll/Resources/Assets.xcassets/Illustrations/`
(one image set each, Preserve Vector Data on; the folder is rebuilt every run, never edit it). The app names them
through `Illustration` in `Syll/DesignSystem/Components/Illustration.swift`: `SpotTile` (tile in the ramp's 50 step),
`IllustrationScene` (the object alone, centred), `IllustrationImage` (bare). A new or renamed file needs its case there;
`IllustrationAssetTests` fails otherwise. Directional art (plane, flying envelope) is mirrored in RTL by the enum.
CoreSVG renders every feature gen.py uses (clipPath, fill-opacity, arcs, dash patterns): to compare with the browser,
run `TEST_RUNNER_ILLUSTRATION_DUMP=<folder> xcodebuild … test -only-testing:VocabFlowTests/IllustrationAssetTests`.
The pictures are decorative: hidden from VoiceOver; the meaning is in the title and line under them.

Motion: `gen.py` also copies `design/illustrations/motion/<name>.json` to `Syll/Resources/Animations/Motion/motion-<name>.json`
(rebuilt every run). The app plays one through `IllustrationMotion(art:)` (`Syll/DesignSystem/Components/IllustrationMotion.swift`):
once, `MotionTokens.illustrationLead` after it appears, still with reduced motion. A new moving picture needs its case in
`Illustration.moving`; `IllustrationAssetTests.testEveryMotionLoads` checks the file is there and fits the SVG.
