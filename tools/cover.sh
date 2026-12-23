#!/bin/bash
# cover.sh set WxH out.png [args]
cd /home/user/kul; S=$1; R=$2; O=$3; shift 3; timeout ${TL:-400} xvfb-run -a -s "-screen 0 ${R}x24" godot --path . --resolution $R --rendering-driver vulkan --audio-driver Dummy -- play fresh dev=cover set=$S out=$O "$@" 2>&1 | grep -E "COVER|SCRIPT|at: .*gd" | head
