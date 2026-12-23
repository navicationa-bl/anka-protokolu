#!/bin/bash
# shots.sh name,name.. [args] : stills of the running game (R=WxH), files s_*.jpg in the scratchpad
grep -q bad=0 <(/home/user/pipeline2/chk.sh) || { /home/user/pipeline2/chk.sh | tail -5; exit 1; }
S=/tmp/claude-0/s/745991232482/scratchpad; cd /home/user/kul; R=${R:-1280x720}; L=$1; shift; P="play fresh"; [ "$L" = title ] && P="fresh"
timeout ${TL:-500} xvfb-run -a -s "-screen 0 ${R}x24" godot --path . --resolution $R --rendering-driver vulkan --audio-driver Dummy -- $P dev=shots shots="$L" "$@" > $S/shots.log 2>&1; echo rc=$?; grep -E "^SHOT|base prob" $S/shots.log; grep -E "SCRIPT ERROR|^ERROR" -A1 $S/shots.log | grep -vE "^--|leaked|in use|ObjectDB|cleanup|clear" | sort | uniq -c | head -${H:-12}
