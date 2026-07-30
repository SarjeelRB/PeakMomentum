import http.server
import socketserver
from urllib.parse import parse_qs, urlparse

PORT = 8080

class NoCacheHandler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/' or self.path == '/index.html':
            self.path = '/app.html'
        return super().do_GET()

    def do_POST(self):
        if self.path.startswith('/restore'):
            query = parse_qs(urlparse(self.path).query)
            filename = query.get('file', [None])[0]
            if filename:
                content_length = int(self.headers['Content-Length'])
                post_data = self.rfile.read(content_length)
                # Write to the file in the current directory
                with open(filename, 'wb') as f:
                    f.write(post_data)
                self.send_response(200)
                self.send_header('Content-Type', 'text/plain')
                self.send_header('Access-Control-Allow-Origin', '*')
                self.end_headers()
                self.wfile.write(b'Success')
                print(f"Successfully restored file: {filename}")
                return
        self.send_error(404, "File not found")

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache, no-store, must-revalidate")
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        self.send_header('Access-Control-Allow-Origin', '*')
        super().end_headers()

socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(("", PORT), NoCacheHandler) as httpd:
    print(f"Serving on http://0.0.0.0:{PORT} (no-cache)")
    httpd.serve_forever()
