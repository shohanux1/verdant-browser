#!/usr/bin/env python3
"""Serves BenchmarkFixtures on localhost with real HTTP 302 redirects at /redirect/N."""
import http.server, os, re, sys

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "BenchmarkFixtures")

class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def do_GET(self):
        match = re.fullmatch(r"/redirect/(\d+)", self.path)
        if match:
            hops = int(match.group(1))
            self.send_response(302)
            self.send_header("Location", f"/redirect/{hops - 1}" if hops > 1 else "/landing.html")
            self.end_headers()
            return
        super().do_GET()

    def do_POST(self):
        self.send_response(200); self.send_header("Content-Type", "text/plain"); self.end_headers()
        self.wfile.write(b"received")

    def log_message(self, *args):
        pass

http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
