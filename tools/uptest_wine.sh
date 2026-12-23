#!/bin/bash
# the Windows build of the engine under Wine: same swap, Windows file locking. uptest_wine.sh <seconds> [extra game args]
U=/home/user/uptest; D=$U/wine; N=$1; MODE=${2:---headless}; P=8950; T=~/.local/share/godot/export_templates/4.8.stable/windows_release_x86_64.exe; rm -rf $D/oyun $D/r; mkdir -p $D/oyun $D/r
cp $T $D/oyun/AnkaProtokolu.exe; cp -l $U/a/AnkaProtokolu.pck $D/oyun/; cp $T $D/r/guncelleme-windows.exe; printf 'yeni' >> $D/r/guncelleme-windows.exe; cp -l $U/r/guncelleme-linux.pck $D/r/guncelleme-windows.pck
/home/user/tools/venv/bin/python -I - $D/r $U/r <<'P'
import sys,json,subprocess
R,L=sys.argv[1:]; F=[]
for k,n in(('exe','guncelleme-windows.exe'),('pck','guncelleme-windows.pck')): subprocess.run([sys.executable,'/home/user/pipeline2/guncelleme.py','index',R+'/'+n,R+'/'+n+'.idx'],check=True); x=json.load(open(R+'/'+n+'.json')); F.append(dict(kind=k,url=n,idx=n+'.idx',size=x['size'],sha=x['sha']))
json.dump({'v':'2.1.99','imza':'','files':{'windows':F}},open(R+'/guncelleme.json','w'))
P
/home/user/tools/venv/bin/python -I /home/user/pipeline2/uptest_serve.py $D/r $P & SP=$!
cat > $D/x.sh <<X
cd $D/oyun; /usr/lib/wine/wine64 AnkaProtokolu.exe $MODE -- guncel=http://127.0.0.1:$P/ > $D/run.log 2>&1 &
for i in \$(seq 1 $N); do sleep 1; ls -s --block-size=M $D/oyun | awk 'NR>1{printf "%s=%s ",\$2,\$1}' >> $D/files.log; echo >> $D/files.log; done; ps ax | grep -c "[A]nkaProtokolu.exe"; wineserver -k; true
X
: > $D/files.log; env -i HOME=$HOME PATH=/usr/lib/wine:/usr/bin:/bin WINEPREFIX=$D/pre2 WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" timeout $((N+30)) xvfb-run -a -s "-screen 0 1280x720x24" bash $D/x.sh
kill $SP; grep -aE "guncelleme|SCRIPT|gd:|Godot" $D/run.log | sort | uniq -c | head; uniq $D/files.log | sed 's/AnkaProtokolu/A/g' | tail -10; sha256sum $D/oyun/*.pck $D/oyun/*.exe $D/r/*.pck $D/r/*.exe | cut -c1-12,65-
