# [0.9.6] เซิร์ฟเวอร์จำลอง backend สำหรับ Test/online_log_test (python3 Tools/mock_backend.py <ไฟล์จดคำขอ> · 127.0.0.1:8097)
import http.server, json, sys
LOG=sys.argv[1]
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self,*a): pass
    def do_POST(self):
        n=int(self.headers.get('Content-Length',0)); body=self.rfile.read(n).decode()
        open(LOG,'a').write(json.dumps({"path":self.path,"body":json.loads(body) if body else None})+"\n")
        if self.path=="/register":
            b=json.loads(body); out={"msg":"ok","player_id":b["player_id"]}; code=201
        elif self.path.startswith("/log/"):
            out={"inserted":len(json.loads(body)["events"])}; code=200
        else:
            out={"msg":"ok"}; code=201
        d=json.dumps(out).encode(); self.send_response(code); self.send_header("Content-Type","application/json"); self.send_header("Content-Length",str(len(d))); self.end_headers(); self.wfile.write(d)
http.server.HTTPServer(("127.0.0.1",8097),H).serve_forever()
