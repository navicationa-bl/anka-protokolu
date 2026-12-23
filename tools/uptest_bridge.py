"""Lets an exported game on this proxied machine talk to the real releases: uptest_bridge.py <port>. Counts what GitHub sends."""
import sys,http.server,urllib.request,urllib.error
B='https://github.com/navicationa-bl/anka-protokolu/releases/'; T=[0,0]
class H(http.server.BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def log_message(s,*a): pass
    def do_GET(s):
        q=urllib.request.Request(B+s.path.lstrip('/'),headers={'User-Agent':'AnkaProtokolu',**({'Range':s.headers['Range']} if s.headers.get('Range') else {})})
        try: r=urllib.request.urlopen(q,timeout=60)
        except urllib.error.HTTPError as e: s.send_response(e.code); s.send_header('Content-Length','0'); s.end_headers(); return
        s.send_response(r.status); s.send_header('Content-Length',r.headers['Content-Length']); s.end_headers(); n=0
        while True:
            b=r.read(1<<18)
            if not b: break
            s.wfile.write(b); n+=len(b)
        T[0]+=1; T[1]+=n; print(r.status,s.path,s.headers.get('Range',''),n,'| toplam',*T,flush=True)
http.server.ThreadingHTTPServer(('127.0.0.1',int(sys.argv[1])),H).serve_forever()
