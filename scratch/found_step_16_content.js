Created At: 2026-06-23T16:05:04Z
Completed At: 2026-06-23T16:05:04Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/server.py`
Total Lines: 21
Total Bytes: 640
Showing lines 1 to 21
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
1: import http.server
2: import socketserver
3: 
4: PORT = 8080
5: 
6: class NoCacheHandler(http.server.SimpleHTTPRequestHandler):
7:     def do_GET(self):
8:         if self.path == '/' or self.path == '/index.html':
9:             self.path = '/app.html'
10:         return super().do_GET()
11: 
12:     def end_headers(self):
13:         self.send_header("Cache-Control", "no-cache, no-store, must-revalidate")
14:         self.send_header("Pragma", "no-cache")
15:         self.send_header("Expires", "0")
16:         super().end_headers()
17: 
18: with socketserver.TCPServer(("", PORT), NoCacheHandler) as httpd:
19:     print(f"Serving on http://0.0.0.0:{PORT} (no-cache)")
20:     httpd.serve_forever()
21: 
The above content shows the entire, complete file contents of the requested file.
