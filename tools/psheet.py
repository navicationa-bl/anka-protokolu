import sys; from PIL import Image
U='/home/user/kul/assets/ui/'; ids=sys.argv[1].split(','); w,h=480,672; o=Image.new('RGB',(w*len(ids),h+240),(58,52,62))
for k,i in enumerate(ids):
    try: a=Image.open(U+'art_%s.webp'%i).convert('RGBA').resize((w,h)); o.paste(a,(k*w,0),a)
    except Exception: pass
    f=Image.open(U+'face_%s.webp'%i).convert('RGBA').resize((240,240)); o.paste(f,(k*w+120,h),f)
o.save('/tmp/claude-0/s/745991232482/scratchpad/n.jpg',quality=90)
