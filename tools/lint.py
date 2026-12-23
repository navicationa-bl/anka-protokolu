import re,sys
# list one-line conditionals in the middle of a line, with what ends up inside them
for f in sys.argv[1:]:
    for n,l in enumerate(open(f),1):
        s=l.rstrip('\n'); d=0; q=None; parts=[]; cur=''; 
        i=0
        while i<len(s):
            c=s[i]
            if q:
                cur+=c
                if c=='\\': i+=1; cur+=s[i]
                elif c==q: q=None
            elif c in '"\'': q=c; cur+=c
            elif c=='#': break
            else:
                if c in '([{': d+=1
                if c in ')]}': d-=1
                if c==';' and d==0: parts.append(cur.strip()); cur=''
                else: cur+=c
            i+=1
        parts.append(cur.strip())
        for k,p in enumerate(parts):
            if re.match(r'(if|for|while|elif|else)\b',p) and k>0 and k<len(parts)-1: print(f.split('/')[-1],n,'|',' ;; '.join(x[:90] for x in parts[k:k+4])[:300])
# "if A: if B: x" followed by elif/else on the next line binds to the INNER if
for f in sys.argv[1:]:
    L=open(f).read().split('\n')
    for i,l in enumerate(L[:-1]):
        j=i+1
        if re.match(r'\t*(elif|else)\b',L[j]) and len(re.findall(r'(?:^|[\s:;])(?:if|for|while)\s[^"]*?:\s',re.sub(r'"[^"]*"','""',l)))>1 and (len(l)-len(l.lstrip('\t')))==(len(L[j])-len(L[j].lstrip('\t'))): print('ELSE-BIND',f.split('/')[-1],i+1,l.strip()[:170],' >> ',L[j].strip()[:60])
