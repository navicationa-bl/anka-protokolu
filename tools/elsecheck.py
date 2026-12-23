"""Finds else/elif branches that GDScript binds to the last inline `if` of the line above instead of the block the indentation suggests."""
import re,glob
def ind(l): return len(l)-len(l.lstrip('\t'))
def strip(s): # blank out strings and comments
    s=re.sub(r'"(\\.|[^"\\])*"',lambda m:'"'+'_'*(len(m.group(0))-2)+'"',s); return s.split('#')[0]
n=0
for f in sorted(glob.glob('/home/user/kul/scripts/*.gd')+glob.glob('/home/user/kul/dev/*.gd')):
    L=open(f).read().split('\n')
    for i,l in enumerate(L):
        t=l.strip()
        if not re.match(r'(else:|elif )',t): continue
        d=ind(l); j=i-1
        while j>=0 and (not L[j].strip() or L[j].strip().startswith('#')): j-=1
        if ind(L[j])!=d: continue          # normal block above
        p=strip(L[j].strip()); k=[m.start() for m in re.finditer(r'(?:^|[:;] )(?:if|elif) ',p)]
        if len(k)>1: n+=1; print('%s:%d: %s\n      -> %d: %s'%(f.split('/')[-1],j+1,L[j].strip()[:200],i+1,t[:110]))
print('suspicious',n)
