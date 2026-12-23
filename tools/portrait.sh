#!/bin/bash
cd /home/user/kul; timeout 290 xvfb-run -a -s "-screen 0 640x480x24" godot --path . --rendering-driver vulkan --resolution 320x240 res://dev/portrait.tscn -- ids=$1 2>&1 | grep -E "SCRIPT|SHADER|ERROR|ok|at:" | grep -v -E "ALSA|status < 0|icon_192|image_loader|audio|snd_|leaked|ObjectDB"
