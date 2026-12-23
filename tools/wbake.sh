#!/bin/bash
# engine-side bake in 4 processes; removes only the files this same script writes
cd /home/user/kul; for d in c i t s m; do mkdir -p assets/world/$d; find assets/world/$d -name '*.res' -delete; done
for i in 0 1 2 3; do timeout 110 godot --headless --path . -s res://dev/wbake.gd -- $i 4 2>&1 | grep -vE "^$|Godot" | head -5 & done; wait
