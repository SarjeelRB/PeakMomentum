Created At: 2026-06-23T16:05:12Z
Completed At: 2026-06-23T16:05:12Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/qrcode.html`
Total Lines: 239
Total Bytes: 5417
Showing lines 1 to 239
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
1: <!DOCTYPE html>
2: <html lang="en">
3: <head>
4: <meta charset="utf-8"/>
5: <meta name="viewport" content="width=device-width,initial-scale=1.0"/>
6: <title>PeakMomentum QR Code</title>
7: <link href="https://fonts.googleapis.com/css2?family=Epilogue:wght@900&family=Manrope:wght@500;700&display=swap" rel="stylesheet"/>
8: <script src="https://cdnjs.cloudflare.com/ajax/libs/qrcodejs/1.0.0/qrcode.min.js"></script>
9: <style>
10:   * { box-sizing: border-box; margin: 0; padding: 0; }
11:   body {
12:     background: #0e0e0e;
13:     color: #fff;
14:     font-family: Manrope, sans-serif;
15:     min-height: 100vh;
16:     display: flex;
17:     align-items: center;
18:     justify-content: center;
19:     padding: 24px;
20:   }
21: 
22:   .card {
23:     background: #1a1a1a;
24:     border-radius: 28px;
25:     padding: 36px 32px;
26:     max-width: 380px;
27:     width: 100%;
28:     text-align: center;
29:     box-shadow: 0 0 60px rgba(255, 144, 106, 0.12), 0 20px 60px rgba(0,0,0,0.5);
30:     border: 1px solid rgba(255,144,106,0.12);
31:     position: relative;
32:     overflow: hidden;
33:   }
34: 
35:   .glow {
36:     position: absolute;
37:     top: -60px; left: 50%; transform: translateX(-50%);
38:     width: 280px; height: 280px;
39:     background: rgba(255, 144, 106, 0.08);
40:     border-radius: 50%;
41:     filter: blur(60px);
42:     pointer-events: none;
43:   }
44: 
45:   .logo-row {
46:     display: flex;
47:     align-items: center;
48:     justify-content: center;
49:     gap: 8px;
50:     margin-bottom: 6px;
51:   }
52: 
53:   .bolt {
54:     font-size: 22px;
55: 
<truncated 2930 bytes>
:active { transform: scale(0.97); opacity: 0.85; }
178: </style>
179: </head>
180: <body>
181: <div class="card">
182:   <div class="glow"></div>
183: 
184:   <div class="logo-row">
185:     <span class="bolt">⚡</span>
186:     <span class="app-name">PeakMomentum</span>
187:   </div>
188:   <div class="tagline">Habit Tracker · PWA</div>
189: 
190:   <div class="badge">📱 Scan to Open</div>
191: 
192:   <div class="qr-wrapper">
193:     <div id="qrcode"></div>
194:   </div>
195: 
196:   <p class="instruction">
197:     Open this file on a device on the <strong>same Wi-Fi</strong>, or serve it with a local server and scan the QR below.
198:   </p>
199: 
200:   <div class="url-box" id="url-display">Generating URL...</div>
201: 
202:   <div class="separator"></div>
203: 
204:   <p class="note">
205:     💡 To share across devices, serve with <code>npx serve .</code> in the project folder, then replace the URL above with your local IP (e.g. 192.168.x.x:3000).
206:   </p>
207: 
208:   <div class="separator"></div>
209: 
210:   <button class="copy-btn" onclick="copyURL()">Copy URL</button>
211: </div>
212: 
213: <script>
214:   // Use local network IP so phone on same Wi-Fi can access it
215:   const url = 'http://10.41.8.87:8080/app.html';
216:   document.getElementById('url-display').textContent = url;
217: 
218:   new QRCode(document.getElementById('qrcode'), {
219:     text: url,
220:     width: 220,
221:     height: 220,
222:     colorDark: '#000000',
223:     colorLight: '#ffffff',
224:     correctLevel: QRCode.CorrectLevel.M
225:   });
226: 
227:   function copyURL() {
228:     navigator.clipboard.writeText(url).then(() => {
229:       const btn = document.querySelector('.copy-btn');
230:       btn.textContent = '✓ Copied!';
231:       setTimeout(() => btn.textContent = 'Copy URL', 2000);
232:     }).catch(() => {
233:       prompt('Copy this URL:', url);
234:     });
235:   }
236: </script>
237: </body>
238: </html>
239: 
The above content shows the entire, complete file contents of the requested file.
