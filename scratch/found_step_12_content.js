Created At: 2026-06-23T16:04:50Z
Completed At: 2026-06-23T16:04:50Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/app.html`
Total Lines: 844
Total Bytes: 39529
Showing lines 1 to 800
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
1: <!DOCTYPE html>
2: <html class="dark" lang="en">
3: <head>
4: <meta charset="utf-8"/>
5: <meta http-equiv="Cache-Control" content="no-cache, no-store, must-revalidate"/>
6: <meta http-equiv="Pragma" content="no-cache"/>
7: <meta http-equiv="Expires" content="0"/>
8: <meta name="viewport" content="width=device-width,initial-scale=1.0,maximum-scale=1.0"/>
9: <title>PeakMomentum</title>
10: <link rel="manifest" href="/manifest.json"/>
11: <meta name="theme-color" content="#ff906a"/>
12: <meta name="apple-mobile-web-app-capable" content="yes"/>
13: <meta name="apple-mobile-web-app-status-bar-style" content="black-translucent"/>
14: <meta name="apple-mobile-web-app-title" content="PeakMomentum"/>
15: <link rel="apple-touch-icon" href="/icon-192.png"/>
16: <script src="https://cdn.tailwindcss.com?plugins=forms,container-queries"></script>
17: <link href="https://fonts.googleapis.com/css2?family=Epilogue:wght@400;700;800;900&family=Manrope:wght@400;500;600;700&display=swap" rel="stylesheet"/>
18: <link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&display=swap" rel="stylesheet"/>
19: <script id="tw">tailwind.config={darkMode:"class",theme:{extend:{colors:{"primary":"#ff906a","primary-container":"#ff7949","on-primary":"#591700","secondary":"#fc7d75","on-secondary":"#530006","tertiary":"#f5b2ff","on-tertiary":"#68207b","surface":"#0e0e0e","surface-container-lowest":"#000000","surface-container-low":"#131313","surface-container":"#1a1a1a","surface-container-high":"#20201f","surface-container-highest":"#262626","surface-variant":"#262626","on
<truncated 38599 bytes>
type="number" min="1" max="12" placeholder="HH"
783:             style="width:100%;background:#2a2938;color:#fff;border:2px solid var(--primary);border-radius:14px;padding:16px 12px;font-size:36px;font-family:Epilogue,sans-serif;font-weight:900;text-align:center;outline:none;-moz-appearance:textfield;"
784:             oninput="TP._kbInput()" />
785:           <div style="font-size:10px;font-weight:700;color:var(--text-sub);text-align:center;margin-top:4px;letter-spacing:.1em;">HOUR</div>
786:         </div>
787:         <span style="font-size:40px;font-weight:900;color:rgba(255,255,255,0.4);padding-bottom:20px;">:</span>
788:         <div style="position:relative;flex:1;">
789:           <input id="tp-kb-m" type="number" min="0" max="59" placeholder="MM"
790:             style="width:100%;background:#2a2938;color:#fff;border:2px solid rgba(255,255,255,0.15);border-radius:14px;padding:16px 12px;font-size:36px;font-family:Epilogue,sans-serif;font-weight:900;text-align:center;outline:none;-moz-appearance:textfield;"
791:             oninput="TP._kbInput()" />
792:           <div style="font-size:10px;font-weight:700;color:var(--text-sub);text-align:center;margin-top:4px;letter-spacing:.1em;">MINUTE</div>
793:         </div>
794:         <div style="display:flex;flex-direction:column;gap:6px;padding-bottom:20px;">
795:           <button class="tp-ampm-btn active" id="tp-kb-ambtn" onclick="TP.setAP('AM');document.getElementById('tp-kb-ambtn').className='tp-ampm-btn active';document.getElementById('tp-kb-pmbtn').className='tp-ampm-btn';">AM</button>
796:           <button class="tp-ampm-btn" id="tp-kb-pmbtn" onclick="TP.setAP('PM');document.getElementById('tp-kb-pmbtn').className='tp-ampm-btn active';document.getElementById('tp-kb-ambtn').className='tp-ampm-btn';">PM</button>
797:         </div>
798:       </div>
799:     </div>
800: 
The above content does NOT show the entire file contents. If you need to view any lines of the file which were not shown to complete your task, call this tool again to view those lines.
