#!/bin/bash
# sync.sh "message" : mirror the working project into the repository, commit and push the current branch
set -e; R=/home/user/anka; K=/home/user/kul; cd $R
for d in assets dev scenes scripts shaders tools; do rm -rf "$R/$d"; done
for d in assets dev scenes scripts shaders; do cp -a $K/$d $R/$d; done
cp $K/project.godot $K/CREDITS.md $R/; rm -f $R/icon.png $R/icon.png.import; mkdir -p $R/tools
(cd /home/user/pipeline2 && tar cf - --exclude=__pycache__ --exclude=viewer_note.txt --exclude=fonts .) | tar xf - -C $R/tools
touch $R/tools/.gdignore $R/docs/.gdignore; git rm -rq --cached --ignore-unmatch licenses/Microsoft-Rocketbox-MIT.txt; rm -f licenses/Microsoft-Rocketbox-MIT.txt
grep -q '^\*.res' .gitattributes || printf '*.res binary\n*.dat binary\n' >> .gitattributes
git add -A; git diff --cached --quiet && { echo nothing; exit 0; }
git diff --cached --stat | tail -1
git -c user.name="$(git log -1 --format=%an origin/main)" -c user.email="$(git log -1 --format=%ae origin/main)" commit -q -m "$1

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01YF2VZdLwWLyF1aKq2Br7QW"
[ -n "$2" ] || git push -u origin HEAD 2>&1 | tail -2
