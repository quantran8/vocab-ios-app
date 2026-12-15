#!/bin/zsh
# Checks the Lottie versions motion.py builds, before anyone else sees them.
#
#   motion_check.sh <out_dir> <name> [<name> ...]
#
# For each <name> (a key of MOTIONS, e.g. box-card-spot) writes <out_dir>/<name>-frames.png, twelve frames evenly spread on the
# Spot's tile, and prints how far the last frame is from the SVG (pixels off by more than 8 and by more than 64 of 255,
# at 4×). Read the PNG: nothing may leave the canvas or show through a part it should be behind. The last frame must
# match: a few hundred pixels off by >8 is antialiasing; any real number off by >64 means the end pose is not the SVG.
# Uses lottie-web from jsDelivr, as the mockup does.
set -e
OUT=$1; shift
ROOT=${0:A:h:h:h:h}
DIR=$ROOT/design/illustrations
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
LW="https://cdn.jsdelivr.net/npm/lottie-web@5.12.2/build/player/lottie.min.js"
TMP=$(mktemp -d)
shoot() { "$CHROME" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files \
  --virtual-time-budget=4000 --screenshot=$1 --window-size=$2 "file://$3" 2>/dev/null; }
for n in "$@"; do
  JSON=$DIR/motion/$n.json
  read W H <<< "$(python3 -I -c "import json,sys; d=json.load(open(sys.argv[1])); print(d['w'], d['h'])" $JSON)"
  cat > $TMP/frames.html <<EOF
<body style="margin:0;background:#fff;font:12px -apple-system;color:#80808C;display:flex;flex-wrap:wrap;gap:16px;padding:16px">
<script src="$LW"></script><script>
const data = $(cat $JSON);
const add = (label, el) => { const d = document.createElement('div'); d.style.cssText = 'display:flex;flex-direction:column;align-items:center';
  el.style.cssText = 'width:200px;height:' + Math.round(200 * $H / $W) + 'px;background:#F4F4F6;border-radius:16px'; d.append(el, label); document.body.append(d); return el; };
const n = data.op - 1;
for (const f of [...Array(11).keys()].map(k => Math.round(k * n / 11)).concat(n)) {
  const a = lottie.loadAnimation({container: add('frame ' + f, document.createElement('div')), renderer: 'svg', loop: false, autoplay: false, animationData: structuredClone(data)});
  a.goToAndStop(f, true);
}
if ($( [[ -f $DIR/$n.svg ]] && print true || print false )) { const img = document.createElement('img'); img.src = 'file://$DIR/$n.svg'; add('SVG', img); }
</script></body>
EOF
  shoot $OUT/$n-frames.png 1450,$(( 3 * (200 * H / W + 40) + 40 )) $TMP/frames.html
  if [[ ! -f $DIR/$n.svg ]]; then   # generated (confetti): no still picture to match
    print "$n: generated, no SVG to compare\n  wrote $OUT/$n-frames.png"; continue
  fi
  cat > $TMP/last.html <<EOF
<body style="margin:0;background:#fff"><div id=c style="width:$((W * 4))px;height:$((H * 4))px"></div><script src="$LW"></script>
<script>const d = $(cat $JSON); lottie.loadAnimation({container: c, renderer: 'svg', loop: false, autoplay: false, animationData: d}).goToAndStop(d.op - 1, true);</script></body>
EOF
  print "<body style=\"margin:0;background:#fff\"><img src=\"file://$DIR/$n.svg\" style=\"width:$((W * 4))px;height:$((H * 4))px;display:block\"></body>" > $TMP/svg.html
  shoot $TMP/last.png $((W * 4)),$((H * 4)) $TMP/last.html
  shoot $TMP/svg.png $((W * 4)),$((H * 4)) $TMP/svg.html
  cat > $TMP/diff.html <<'EOF'
<body><script>
const load = s => new Promise(r => { const i = new Image(); i.onload = () => r(i); i.src = s; });
Promise.all([load('last.png'), load('svg.png')]).then(([a, b]) => {
  const px = i => { const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; const x = c.getContext('2d'); x.drawImage(i, 0, 0); return x.getImageData(0, 0, i.width, i.height).data; };
  const A = px(a), B = px(b); let small = 0, big = 0;
  for (let k = 0; k < A.length; k += 4) { const d = Math.max(Math.abs(A[k] - B[k]), Math.abs(A[k+1] - B[k+1]), Math.abs(A[k+2] - B[k+2])); if (d > 8) small++; if (d > 64) big++; }
  document.body.textContent = `RESULT last frame vs SVG: ${small} px off by >8, ${big} px off by >64, of ${A.length / 4}`;
});
</script></body>
EOF
  print -n "$n: "
  "$CHROME" --headless=new --disable-gpu --allow-file-access-from-files --virtual-time-budget=3000 --dump-dom "file://$TMP/diff.html" 2>/dev/null \
    | sed 's/<[^>]*>//g' | grep RESULT | sed 's/RESULT //'
  print "  wrote $OUT/$n-frames.png"
done
