#!/bin/bash
# arena.sh key=val... : headless arena run; prints result and engine errors
cd /home/user/kul; timeout ${TL:-70} godot --headless --path . --fixed-fps ${F:-60} -- fresh arena play dev=combat "$@" 2>&1 | grep -E "SCRIPT ERROR|at: |hits/s|ERROR" | grep -v "ObjectDB\|resources still in use\|leaked\|at: cleanup\|at: clear" | sort | uniq -c | sort -rn | head -${L:-14} | cut -c1-330
