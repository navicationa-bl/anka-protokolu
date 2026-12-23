import sys; from PIL import Image
S='/tmp/claude-0/s/745991232482/scratchpad/'; c=int(sys.argv[1]); N=sys.argv[2].split(','); w=1920//c; h=w*9//16; o=Image.new('RGB',(1920,h*((len(N)+c-1)//c)))
for i,n in enumerate(N):
    try: o.paste(Image.open(S+n+'.jpg').resize((w,h)),((i%c)*w,(i//c)*h))
    except Exception as e: print(n,e)
o.save(S+'grid.jpg',quality=91)
