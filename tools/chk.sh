#!/bin/bash
# fast compile check of the v2 project
cd /home/user/kul; timeout 60 godot --headless --path . res://dev/check.tscn 2>&1 | grep -E "SCRIPT ERROR|reload|BAD|CHECK" | paste -sd'\n' | awk '/SCRIPT ERROR/{e=$0;next} /reload/{sub(/.*\(/,"");print $0, e;next} {print}' | sort -u | grep -v 'Could not resolve class\|Could not find type "Remote"' | cut -c1-260 | head -${1:-40}
