#!/bin/bash
# sched.sh <slug> <manifest.json> <caption.txt>  -> joins parts from tool-results, schedules next free slot, pushes
set -e
S=${SCRATCH:-/tmp/pgw}
T=${TOOL_RESULTS:?set TOOL_RESULTS to the dir where Drive downloads are saved}
slug=$1; W=$S/drive/$slug; mkdir -p $W
[ -s $W/v.mp4 ] || python3 -I /home/user/social-autopost/scripts/drive_join.py "$2" $W/v.mp4 $T
cp "$3" $W/caption.txt
# Instagram max 2200 chars: if over, drop hashtags from the end only (text stays unchanged)
python3 -I - $W/caption.txt <<'PY'
import sys,re;p=sys.argv[1];c=open(p).read().strip();n=len(c)
while len(c)>2200 and re.search(r"\s#\w+$",c): c=re.sub(r"\s#\w+$","",c)
if len(c)!=n: print(f"TRIMMED hashtags {n}->{len(c)} chars")
open(p,"w").write(c)
PY
cd /home/user/social-autopost
git pull -q --rebase origin main
ls posts | grep -q -- "-parentsgodlywarehouse-$slug\$" && { echo "already scheduled"; exit 0; }
AT=$(python3 scripts/next_slots.py parentsgodlywarehouse 1)
python3 scripts/new_post.py --account parentsgodlywarehouse --location-id 108424279189115 --thumb-offset 0.5 --caption-file $W/caption.txt --name $slug --at "$AT" $W/v.mp4
git add posts && git commit -q -m "Schedule $slug (auto, from Drive)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014aJQXm9HvMHqJfRyHktEsu"
for i in 1 2 3 4; do git pull -q --rebase origin main && git push -q origin HEAD:main && break; sleep $((2**i)); done
git fetch -q origin main; git log origin/main -1 --oneline; echo "SCHEDULED $slug $AT"
rm -f $W/v.mp4
