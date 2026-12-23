#!/bin/bash
# film.sh NAME key=val... : arena contact sheet, rendered
N=$1; shift; cd /home/user/kul; timeout ${TL:-110} xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver vulkan --resolution ${R:-960x540} --fixed-fps ${F:-30} -- fresh arena play dev=combat shots=$N q=2 "$@" > /tmp/film_$N.log 2>&1; grep -E "SCRIPT|ERROR|at:" /tmp/film_$N.log | grep -v "ALSA\|status < 0\|leaked\|cleanup\|ObjectDB\|resources" | sort | uniq -c | sort -rn | head -8 | cut -c1-300
