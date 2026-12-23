"""Lists one-line ifs that are not the first statement of their line and whose body holds more than one statement:
in GDScript everything after `if x:` on the same line belongs to it, so a trailing statement may be bound to the wrong if."""
import re,glob,sys
def split(s):
    out=[];d=0;q=None;cur='';i=0
    while i<len(s):
        c=s[i]
        if q:
            cur+=c
            if c=='\\': cur+=s[i+1]; i+=1
            elif c==q: q=None
        elif c in '"\'': q=c; cur+=c
        elif c in '([{': d+=1; cur+=c
        elif c in ')]}': d-=1; cur+=c
        elif c=='#' and d==0: break
        elif c==';' and d==0: out.append(cur.strip()); cur=''
        else: cur+=c
        i+=1
    if cur.strip(): out.append(cur.strip())
    return out
def colon(s): # end of the condition
    d=0;q=None
    for i,c in enumerate(s):
        if q:
            if c==q and s[i-1]!='\\': q=None
        elif c in '"\'': q=c
        elif c in '([{': d+=1
        elif c in ')]}': d-=1
        elif c==':' and d==0 and s[i+1:i+2]!='=': return i
    return -1
n=0
for f in sorted(glob.glob('/home/user/kul/scripts/*.gd')):
    for ln,l in enumerate(open(f),1):
        st=split(l.strip())
        for k,x in enumerate(st):
            m=re.search(r'(^|: )(if|for|while) ',x)
            if not m: continue
            # innermost block opener in this statement that is not at the start of the line
            pos=[a.start() for a in re.finditer(r'(?:^|(?<=: ))(?:if|for|while) ',x)]
            nested=len(pos)>1 or k>0
            rest=st[k+1:]
            c=colon(x[pos[-1]:]); body=x[pos[-1]+c+1:].strip() if c>=0 else ''
            if nested and body and rest and len(pos)>1:
                n+=1; print('%s:%d: %s ;;; %s'%(f.split('/')[-1],ln,x[:150],' ; '.join(rest)[:170])); break
print(n)
