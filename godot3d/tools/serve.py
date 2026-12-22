"""只向同一局域网提供导出的网页文件，不提供工程、目录列表或存档。"""
import gzip
import ipaddress
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import subprocess
import sys
from urllib.parse import urlsplit

base = Path(__file__).resolve().parents[1] / "build"
types = {"html":"text/html; charset=utf-8","js":"text/javascript","wasm":"application/wasm",
         "png":"image/png","pck":"application/octet-stream","json":"application/manifest+json"}
assets = {}
for f in base.glob("index.*"):
    ext = f.suffix[1:]
    if f.is_symlink() or ext not in types:
        continue
    body = f.read_bytes()
    assets["/"+f.name] = (types[ext], body, gzip.compress(body, compresslevel=2) if ext!="png" else None)
if not all("/index."+ext in assets for ext in ["html","js","pck","wasm"]):
    sys.exit("请先导出 Web 模板和游戏资源。")

class Web(BaseHTTPRequestHandler):
    def do_GET(self):
        path = urlsplit(self.path).path
        asset = assets.get("/index.html" if path == "/" else path)
        if not asset or not ipaddress.ip_address(self.client_address[0]).is_private:
            self.send_error(404)
            return
        mime, body, compressed = asset
        self.send_response(200)
        self.send_header("Content-Type",mime)
        self.send_header("Cache-Control","no-cache")
        self.send_header("Vary","Accept-Encoding")
        if compressed and "gzip" in self.headers.get("Accept-Encoding",""):
            body = compressed
            self.send_header("Content-Encoding","gzip")
        self.send_header("Content-Length",str(len(body)))
        self.end_headers()
        if self.command=="GET":
            self.wfile.write(body)

    do_HEAD=do_GET

if __name__=="__main__":
    addr = subprocess.check_output(["ipconfig","getifaddr","en0"],text=True).strip()
    if not ipaddress.ip_address(addr).is_private:
        sys.exit("请连接私人 Wi-Fi 后重试。")
    with ThreadingHTTPServer((addr,5210),Web) as httpd:
        print(f"请在同一 Wi-Fi 的 iPad Safari 中打开 http://{addr}:5210/",flush=True)
        print("保持本窗口开启，按 Control+C 停止共享。",flush=True)
        try: httpd.serve_forever()
        except KeyboardInterrupt: pass
