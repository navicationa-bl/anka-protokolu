#!/bin/bash
# tour.sh WxH "shots" [q] : stills + one sheet n.jpg
cd /home/user/kul; timeout 170 xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver vulkan --resolution $1 res://dev/tour.tscn -- "shots=$2" q=${3:-2} 2>&1 | grep -E "SCRIPT|SHADER|ERROR|draws|build|at:" | grep -v -E "ALSA|status < 0|icon_192|image_loader|audio|snd_" | head -${LN:-24}
/home/user/tools/venv/bin/python - "$2" <<'P'
import sys; from PIL import Image
S='/tmp/claude-0/s/745991232482/scratchpad/'; n=[s.split(':')[0] for s in sys.argv[1].split(';')]; I=[Image.open(S+'t_%s.jpg'%k) for k in n]; c=2 if len(I)>1 else 1; w=1000 if c==2 else 1600; h=int(w*I[0].height/I[0].width); r=(len(I)+c-1)//c; o=Image.new('RGB',(w*c,h*r)); [o.paste(i.resize((w,h)),((k%c)*w,(k//c)*h)) for k,i in enumerate(I)]; o.save(S+'n.jpg',quality=88)
P
