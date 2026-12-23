#!/bin/bash
# wv.sh WxH key=val.. : one still from the world preview scene
R=$1; shift; cd /home/user/kul; timeout 90 xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver vulkan --resolution $R res://dev/wview.tscn -- "$@" 2>&1 | grep -E "SCRIPT|SHADER|ERROR|error|tris|at:" | grep -v -E "ALSA|alsa|status < 0|icon_192|image_loader|audio" | head -12
