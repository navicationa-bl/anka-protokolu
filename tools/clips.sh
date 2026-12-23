#!/bin/bash
# clips.sh NAME WxH key=val... : contact sheet of animation clips
N=$1; R=$2; shift 2; cd /home/user/kul; O=/tmp/claude-0/s/745991232482/scratchpad/$N.jpg
timeout 100 xvfb-run -a -s "-screen 0 ${R}x24" godot --path . --rendering-driver vulkan --rendering-method ${M:-forward_plus} --windowed --resolution $R ${SC:-res://dev/clips.tscn} -- out=$O "$@" > /tmp/clips_$N.log 2>&1; echo "rc=$?"; grep -E 'ERROR|at:' /tmp/clips_$N.log | grep -vE 'vsync|audio|ALSA|leaked|RID|ObjectDB|ERR_CANT_OPEN' | sort | uniq -c | head -12
