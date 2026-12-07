#!/bin/zsh
# Renders illustration SVGs so they can be inspected before anyone else sees them.
#
#   render.sh <out.png> <name> [<name> ...]
#
# Each <name> is a file in design/illustrations without ".svg" (e.g. jar, jar-spot). Every file is drawn large (300px
# wide) and, for names ending in -spot, also at 56 and 40 pt on a tinted 20-radius tile, as the app shows Spots.
# Read the PNG afterwards and check it against the checklist in SKILL.md.
set -e
OUTPNG=$1; shift
ROOT=${0:A:h:h:h:h}
DIR=$ROOT/design/illustrations
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
TMP=$(mktemp -d)/render.html
{
  print '<body style="margin:0;background:#fff;display:flex;flex-wrap:wrap;gap:36px;align-items:flex-end;padding:24px;font:12px -apple-system;color:#A3A3AE">'
  for n in "$@"; do
    print "<div style=\"display:flex;flex-direction:column;align-items:center;gap:6px\"><img src=\"file://$DIR/$n.svg\" style=\"width:300px\">$n</div>"
    if [[ $n == *-spot ]]; then
      for s in 56 40; do
        print "<div style=\"display:flex;flex-direction:column;align-items:center;gap:6px\"><div style=\"background:#EEF3FD;border-radius:20px;width:$((s+16))px;height:$((s+16))px;display:grid;place-items:center\"><img src=\"file://$DIR/$n.svg\" style=\"width:${s}px;height:${s}px\"></div>$s</div>"
      done
    fi
  done
  print '</body>'
} > $TMP
"$CHROME" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files \
  --screenshot=$OUTPNG --window-size=${RENDER_W:-1400},${RENDER_H:-560} "file://$TMP" 2>/dev/null
print "wrote $OUTPNG"
