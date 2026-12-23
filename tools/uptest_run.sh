#!/bin/bash
# uptest_run.sh <name> <mode> <seconds> : an old copy in uptest/<name> meets the stand-in release. mode - | cut | bad | off ; BIG=1 forces a large download ; KILL=n kills and restarts the game after n s ; ARGS, SHOTS
U=/home/user/uptest; S=/tmp/claude-0/s/745991232482/scratchpad; D=$U/$1; M=$2; N=${3:-30}; P=$((8100+RANDOM%800)); rm -rf "$D"; mkdir -p $D/oyun $D/data $D/r; cp -l $U/a/* $D/oyun/; cp -l $U/r/* $D/r/
[ -n "$BIG" ] && /home/user/tools/venv/bin/python -I - $D/r/guncelleme-linux.pck.idx <<'P'
import sys,gzip,json,os
p=sys.argv[1]; x=json.loads(gzip.decompress(open(p,'rb').read())); k=0
for s in x['seg']:
    if s[2]!='!': k+=1; s[2]=('0'*32 if k%4==0 else s[2])
os.remove(p); open(p,'wb').write(gzip.compress(json.dumps(x).encode()))
P
[ "$M" = off ] || { /home/user/tools/venv/bin/python -I /home/user/pipeline2/uptest_serve.py $D/r $P $M & SP=$!; sleep 1; }
cat > $D/x.sh <<X
go() { $D/oyun/AnkaProtokolu.x86_64 --resolution 1280x720 --rendering-driver vulkan --audio-driver Dummy -- guncel=http://127.0.0.1:$P/ $ARGS >> $D/run.log 2>&1 & }
go; for i in \$(seq 1 $N); do sleep 1; ls -s --block-size=M $D/oyun | awk 'NR>1{printf "%s=%s ",\$2,\$1}' >> $D/files.log; echo >> $D/files.log
case " $SHOTS " in *" \$i "*) ffmpeg -loglevel error -y -f x11grab -video_size 1280x720 -i \$DISPLAY -frames:v 1 $S/up_$1_\$i.jpg;; esac; [ "\$i" = "$KILL" ] && { pkill -9 -f "^$D/oyun/Anka"; sleep 1; go; }; done; pkill -f "^$D/oyun/Anka"; true
X
XDG_DATA_HOME=$D/data timeout $((N+40)) xvfb-run -a -s "-screen 0 1280x720x24" bash $D/x.sh > /dev/null 2>&1; [ -n "$SP" ] && kill $SP
{ echo "=== $1 ($M $ARGS)"; grep -E "guncelleme|SCRIPT|gd:" $D/run.log | sort | uniq -c | head -12; uniq $D/files.log | sed 's/AnkaProtokolu/A/g' | tail -${T:-6}; cat $D/sayac_$P.txt 2>/dev/null; echo; sha256sum $D/oyun/AnkaProtokolu.pck $U/r/guncelleme-linux.pck $U/a/AnkaProtokolu.pck | cut -c1-12 | tr '\n' ' '; echo; } > $D/sonuc.txt; cat $D/sonuc.txt; rm -rf $D/oyun
