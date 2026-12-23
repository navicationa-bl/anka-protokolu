#!/bin/bash
# story.sh args... : headless full story run, log in scratchpad/story_$N.log
N=${N:-a}; L=/tmp/claude-0/s/745991232482/scratchpad/story_$N.log; cd /home/user/kul; timeout ${TL:-580} godot --headless --path . --fixed-fps ${F:-60} -- play fresh dev=story "$@" > $L 2>&1; echo "rc=$?"; grep -E "^STORY|long:|own:|ride:" $L; grep -E "NO PATH|STUCK|FELL|TIMEOUT|DEATH|MISSING|CANNOT|hand-feed" $L | head -${H:-30}; grep -E "SCRIPT ERROR|^ERROR" -A1 $L | grep -vE "^--|leaked|in use at exit|ObjectDB" | sort | uniq -c | sort -rn | head -12
