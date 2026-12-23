"""Release server stand-in: uptest_serve.py <dir> <port> [cut|bad] -- redirect like GitHub, byte ranges, optional faults"""
import sys,os,http.server,re,random
D,P=sys.argv[1],int(sys.argv[2]); mode=sys.argv[3] if len(sys.argv)>3 else ''; tot=[0,0]
class H(http.server.BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def log_message(s,*a): pass
    def do_GET(s):
        n=os.path.basename(s.path); p=os.path.join(D,n)
        if not os.path.isfile(p): s.send_response(404); s.send_header('Content-Length','0'); s.end_headers(); return
        if '/download/' in s.path: s.send_response(302); s.send_header('Location','http://127.0.0.1:%d/dosya/%s'%(P,n)); s.send_header('Content-Length','0'); s.end_headers(); return
        size=os.path.getsize(p); m=re.match(r'bytes=(\d+)-(\d+)',s.headers.get('Range','')); a,b=(int(m[1]),int(m[2])) if m else (0,size-1); k=b-a+1; tot[0]+=1
        s.send_response(206 if m else 200); s.send_header('Content-Length',str(k)); s.end_headers(); f=open(p,'rb'); f.seek(a); cut=mode=='cut' and k>200000 and random.random()<.5
        if cut: k//=2
        while k>0:
            x=f.read(min(k,1<<18))
            if mode=='bad' and n.endswith('.pck'): x=bytes([x[0]^255])+x[1:]
            s.wfile.write(x); k-=len(x); tot[1]+=len(x)
        if cut: s.wfile.flush(); s.close_connection=True; s.connection.close()
        open(D+'/../sayac_%d.txt'%P,'w').write('%d istek %d bayt'%tuple(tot))
http.server.ThreadingHTTPServer(('127.0.0.1',P),H).serve_forever()
