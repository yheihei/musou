"""viewer.html を手元で開くサーバー。使い方: serve.py <公開するフォルダ> <書き出しの先>。POST /save で画像を書き出す（#141）"""
import base64, http.server, json, os, sys
os.chdir(sys.argv[1])
OUT = sys.argv[2]
class H(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()
    def log_message(self, *a): pass
    def do_POST(self):
        n = int(self.headers.get("Content-Length", 0))
        body = json.loads(self.rfile.read(n))
        name = os.path.basename(body["name"])
        with open(os.path.join(OUT, name), "wb") as f:
            f.write(base64.b64decode(body["data"].split(",", 1)[1]))
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"ok")
http.server.ThreadingHTTPServer(("127.0.0.1", 8765), H).serve_forever()
