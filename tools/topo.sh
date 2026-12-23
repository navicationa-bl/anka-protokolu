#!/bin/bash
# renders the world from above and paints the in-game map (assets/ui/harita.webp)
cd /home/user/kul; timeout 280 xvfb-run -a -s "-screen 0 640x480x24" godot --path . --rendering-driver vulkan --resolution 320x240 res://dev/topo.tscn 2>&1 | grep -E "SCRIPT|SHADER|ERROR: |tile 33"| grep -v -E "ALSA|icon_192|leaked"
cd /home/user/pipeline2/wgen; /home/user/tools/venv/bin/python ../topo.py
