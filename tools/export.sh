#!/bin/bash
# copies built characters into the game project (textures as lossless webp)
cd /home/user/lab/c; D=/home/user/kul/assets/chars; /home/user/tools/venv/bin/python -I - "$@" <<'P'
import sys,shutil,os,glob
from PIL import Image
from concurrent.futures import ThreadPoolExecutor as T
D='/home/user/kul/assets/chars/'; W='/home/user/kul/assets/weap/'
def go(id_):
    for k in('o','h'):
        im=Image.open(f'{id_}_{k}.png'); im.save(D+f'{id_}_{k}.webp',lossless=True,method=3) if k=='h' else im.save(D+f'{id_}_{k}.webp',quality=95,method=3,exact=True); Image.open(f'{id_}_{k}m.png').save(D+f'{id_}_{k}m.webp',quality=92,method=3)
    shutil.copy(id_+'.glb',D); shutil.copy(id_+'.json',D); print(id_)
ids=sys.argv[1:] or ['lal','nihan','yaren','tomris','sera','leyl','mirsa','boran']
with T(4) as t: list(t.map(go,ids))
for f in glob.glob('w_*.glb'): shutil.copy(f,W)
Image.open('weap.png').save(W+'weap.webp',quality=95,method=4); Image.open('weap_m.png').save(W+'weap_m.webp',quality=92,method=4); shutil.copy('anims.glb',D); shutil.copy('anims.json',D)
P
