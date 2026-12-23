#!/bin/bash
# full world rebuild: land -> place -> bake -> textures -> engine meshes
cd /home/user/pipeline2/wgen; P=/home/user/tools/venv/bin/python; [ "$1" = mats ] && { $P mats.py > /dev/null & }; $P land.py > /tmp/land.log || exit 1; $P place.py > /tmp/place.log || { tail -5 /tmp/place.log; exit 1; }; tail -2 /tmp/place.log; $P bake.py | tail -1; $P tex.py; wait; cp /home/user/lab/w/arr_?.png /home/user/kul/assets/world/; ../wbake.sh | tail -1; cd /home/user/kul; timeout 170 godot --headless --path . --import 2>&1 | grep -E "SCRIPT|SHADER|Parse|ERROR" | head -5
