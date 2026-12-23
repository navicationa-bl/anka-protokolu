#!/bin/bash
# sc.sh ids every [WxH] [q] : stills of scenes, contact sheet n.jpg
S=/tmp/claude-0/s/745991232482/scratchpad; rm -f $S/sc_*.jpg; cd /home/user/kul
timeout ${TL:-280} xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver vulkan --resolution ${3:-960x540} -- play fresh dev=scenes ids=$1 every=$2 q=${4:-2} 2>&1 | grep -E "SCRIPT|SHADER|ERROR|done|at:|SCENES" | grep -v -E "ALSA|status < 0|icon_192|image_loader|audio|snd_|leaked|ObjectDB" | head -${LN:-24}
/home/user/tools/venv/bin/python -I - "$S" ${C:-3} ${OUT:-n} <<'P'
import sys,glob; from PIL import Image
S=sys.argv[1]; c=int(sys.argv[2]); I=[Image.open(f) for f in sorted(glob.glob(S+'/sc_*.jpg'))]
if I:
    w=1950//c; h=int(w*I[0].height/I[0].width); r=(len(I)+c-1)//c; o=Image.new('RGB',(w*c,h*r)); [o.paste(i.resize((w,h)),((k%c)*w,(k//c)*h)) for k,i in enumerate(I)]; o.save(S+"/"+(sys.argv[3] if len(sys.argv)>3 else "n")+".jpg",quality=88); print(len(I),'stills')
P
