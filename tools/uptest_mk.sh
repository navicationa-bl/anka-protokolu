#!/bin/bash
# uptest_mk.sh : exports the project as it is into uptest/a and a slightly changed 2.1.99 into the stand-in release folder uptest/r
set -e; cd /home/user/kul; U=/home/user/uptest; PY=/home/user/tools/venv/bin/python; T=/home/user/pipeline2/guncelleme.py
rm -rf $U/a $U/r; mkdir -p $U/a $U/r; godot --headless --path . --export-release Linux $U/a/AnkaProtokolu.x86_64 > $U/a.log 2>&1
cp project.godot $U/project.keep; cp assets/ui/credits.json $U/credits.keep; cp scripts/quests.gd $U/quests.keep
trap 'cp $U/project.keep project.godot; cp $U/credits.keep assets/ui/credits.json; cp $U/quests.keep scripts/quests.gd' EXIT
sed -i 's/config\/version="[^"]*"/config\/version="2.1.99"/' project.godot; sed -i '$ s/$/ /' assets/ui/credits.json; echo "# deneme" >> scripts/quests.gd; echo 'static func _deneme() -> int: return 7' >> scripts/quests.gd
godot --headless --path . --export-release Linux $U/r/guncelleme-linux.x86_64 > $U/r.log 2>&1
for f in guncelleme-linux.x86_64 guncelleme-linux.pck; do $PY $T index $U/r/$f $U/r/$f.idx; done
$PY - <<P
import json; R='$U/r/'; F=[]
for k,n in(('exe','guncelleme-linux.x86_64'),('pck','guncelleme-linux.pck')): x=json.load(open(R+n+'.json')); F.append(dict(kind=k,url=n,idx=n+'.idx',size=x['size'],sha=x['sha']))
json.dump({'v':'2.1.99','imza':'','files':{'linux':F}},open(R+'guncelleme.json','w'))
P
