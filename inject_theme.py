content = open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', encoding='utf-8').read()

# 1. CSS themes + modal styles to inject before </style>
THEME_CSS = """
:root {
  --bg: #0e0e0e;
  --bg-card: #1a1a1a;
  --bg-card-high: #20201f;
  --bg-variant: #262626;
  --bg-low: #131313;
  --text: #ffffff;
  --text-sub: #adaaaa;
  --primary: #ff906a;
  --primary-dark: #591700;
  --secondary: #fc7d75;
  --tertiary: #f5b2ff;
  --border: #484847;
  --nav-active-bg: #262626;
  --shield-row-bg: #262626;
  --form-input-bg: #262626;
}
[data-theme="light"] {
  --bg: #f5f4f4;
  --bg-card: #ffffff;
  --bg-card-high: #f0eeee;
  --bg-variant: #e3e0e0;
  --bg-low: #ece9e9;
  --text: #1a1a1a;
  --text-sub: #6b6868;
  --primary: #c94f20;
  --primary-dark: #fff0eb;
  --secondary: #c94040;
  --tertiary: #9c27b0;
  --border: #d4d0d0;
  --nav-active-bg: rgba(201,79,32,0.18);
  --shield-row-bg: #e0dede;
  --form-input-bg: #ece9e9;
}
[data-theme="midnight"] {
  --bg: #000000;
  --bg-card: #0d0d0d;
  --bg-card-high: #111111;
  --bg-variant: #1a1a1a;
  --bg-low: #080808;
  --text: #ffffff;
  --text-sub: #888888;
  --primary: #7c6aff;
  --primary-dark: #1a0050;
  --secondary: #a78bfa;
  --tertiary: #f0abfc;
  --border: #2a2a2a;
  --nav-active-bg: #1a1a1a;
  --shield-row-bg: #1a1a1a;
  --form-input-bg: #1a1a1a;
}
[data-theme="aura"] {
  --bg: #0f0a1e;
  --bg-card: #1a1230;
  --bg-card-high: #221840;
  --bg-variant: #2e2050;
  --bg-low: #140d28;
  --text: #ffffff;
  --text-sub: #b09ec0;
  --primary: #d946ef;
  --primary-dark: #3b0048;
  --secondary: #a855f7;
  --tertiary: #fb923c;
  --border: #3d2a60;
  --nav-active-bg: #2e2050;
  --shield-row-bg: #2e2050;
  --form-input-bg: #2e2050;
}
/* Apply CSS vars to all elements */
body { background: var(--bg) !important; color: var(--text) !important; }
.card { background: var(--bg-card) !important; }
header { background: color-mix(in srgb, var(--bg) 80%, transparent) !important; }
nav { background: color-mix(in srgb, var(--bg-card) 92%, transparent) !important; border-top: 1px solid var(--border); backdrop-filter: blur(20px); }
.blade { background: var(--bg-variant) !important; }
.chip { background: var(--bg-variant) !important; color: var(--text-sub) !important; }
.chip.on { background: var(--primary) !important; color: var(--primary-dark) !important; }
.tog { background: var(--bg-variant) !important; }
.tog.on { background: var(--primary) !important; }
.text-primary-ref { color: var(--primary) !important; }
/* Shield rows text adapts to theme */
.shield-row-text { color: var(--text) !important; }
/* Nav items use theme vars — clearly visible when active */
.nav-a { color: var(--text-sub) !important; background-color: transparent !important; }
.nav-a.active { color: var(--primary) !important; background-color: var(--nav-active-bg, #262626) !important; }
/* Fix: Tailwind text-on-surface is hardcoded white — override for light theme */
[data-theme="light"] .text-on-surface { color: var(--text) !important; }
[data-theme="light"] .text-on-surface-variant { color: var(--text-sub) !important; }
/* Theme modal */
.theme-sheet {
  position: fixed; bottom: 0; left: 0; right: 0; z-index: 200;
  background: var(--bg-card); border-radius: 28px 28px 0 0;
  padding: 20px; transform: translateY(100%);
  transition: transform .3s cubic-bezier(.32,0,.67,0);
  border-top: 1px solid var(--border);
}
.theme-sheet.open { transform: translateY(0); }
.theme-overlay { position: fixed; inset: 0; background: rgba(0,0,0,0.6); z-index: 199; display: none; }
.theme-overlay.open { display: block; }
.theme-swatch { width: 52px; height: 52px; border-radius: 16px; border: 3px solid transparent; cursor: pointer; transition: all .2s; }
.theme-swatch.active { border-color: var(--primary); transform: scale(1.12); box-shadow: 0 0 16px rgba(255,144,106,0.5); }
"""

# 2. Theme sheet HTML to inject before </body></html>
THEME_HTML = """
<div class="theme-overlay" id="theme-overlay" onclick="closeTheme()"></div>
<div class="theme-sheet" id="theme-sheet">
  <div style="width:40px;height:4px;background:var(--bg-variant);border-radius:2px;margin:0 auto 20px"></div>
  <div style="font-family:Epilogue,sans-serif;font-size:20px;font-weight:900;margin-bottom:6px">Choose Theme</div>
  <div style="font-size:12px;color:var(--text-sub);margin-bottom:24px">Pick your mood. Change anytime.</div>
  <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:12px;margin-bottom:24px">
    <div style="display:flex;flex-direction:column;align-items:center;gap:8px">
      <div class="theme-swatch active" id="sw-dark" style="background:linear-gradient(135deg,#0e0e0e,#1a1a1a)" onclick="applyTheme('dark','sw-dark')"></div>
      <span style="font-size:11px;font-weight:700;color:var(--text-sub)">Dark</span>
    </div>
    <div style="display:flex;flex-direction:column;align-items:center;gap:8px">
      <div class="theme-swatch" id="sw-light" style="background:linear-gradient(135deg,#f5f4f4,#ffffff)" onclick="applyTheme('light','sw-light')"></div>
      <span style="font-size:11px;font-weight:700;color:var(--text-sub)">Light</span>
    </div>
    <div style="display:flex;flex-direction:column;align-items:center;gap:8px">
      <div class="theme-swatch" id="sw-midnight" style="background:linear-gradient(135deg,#000000,#1a1a1a)" onclick="applyTheme('midnight','sw-midnight')"></div>
      <span style="font-size:11px;font-weight:700;color:var(--text-sub)">Midnight</span>
    </div>
    <div style="display:flex;flex-direction:column;align-items:center;gap:8px">
      <div class="theme-swatch" id="sw-aura" style="background:linear-gradient(135deg,#0f0a1e,#d946ef)" onclick="applyTheme('aura','sw-aura')"></div>
      <span style="font-size:11px;font-weight:700;color:var(--text-sub)">Aura</span>
    </div>
  </div>
  <button onclick="closeTheme()" style="width:100%;padding:14px;border-radius:14px;background:var(--primary);color:var(--primary-dark);font-family:Manrope;font-weight:900;font-size:14px;border:none;cursor:pointer">APPLY</button>
</div>
"""

# 3. Theme JS to inject
THEME_JS = """
// Theme system
function applyTheme(theme, swId) {
  document.documentElement.setAttribute('data-theme', theme);
  document.querySelectorAll('.theme-swatch').forEach(s => s.classList.remove('active'));
  if (swId) document.getElementById(swId).classList.add('active');
  localStorage.setItem('pm-theme', theme);
  // Update settings Theme label
  const lbl = document.getElementById('theme-label');
  if (lbl) lbl.textContent = theme.charAt(0).toUpperCase() + theme.slice(1);
}
function openTheme() {
  document.getElementById('theme-sheet').classList.add('open');
  document.getElementById('theme-overlay').classList.add('open');
}
function closeTheme() {
  document.getElementById('theme-sheet').classList.remove('open');
  document.getElementById('theme-overlay').classList.remove('open');
}
// Load saved theme
(function() {
  const saved = localStorage.getItem('pm-theme') || 'dark';
  const swMap = {dark:'sw-dark',light:'sw-light',midnight:'sw-midnight',aura:'sw-aura'};
  applyTheme(saved, swMap[saved]);
})();
"""

# Inject CSS before </style> (first occurrence near end of styles)
content = content.replace('</style>\n</head>', THEME_CSS + '</style>\n</head>', 1)

# Update the Theme row in settings to have onclick + id for label
content = content.replace(
    '<span class="text-sm font-bold">Theme</span><span class="text-on-surface-variant text-sm font-bold flex items-center gap-1">Dark <span class="material-symbols-outlined text-base">chevron_right</span></span>',
    '<span class="text-sm font-bold">Theme</span><span class="text-on-surface-variant text-sm font-bold flex items-center gap-1" style="cursor:pointer" onclick="openTheme()"><span id="theme-label">Dark</span> <span class="material-symbols-outlined text-base">chevron_right</span></span>'
)

# Inject theme sheet + JS before closing tags
content = content.replace(
    '<script>if("serviceWorker"in navigator)',
    THEME_HTML + '<script>if("serviceWorker"in navigator)'
)

# Inject theme JS after existing JS closing </script>
content = content.replace('</script></body></html>', THEME_JS + '</script></body></html>')

open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', 'w', encoding='utf-8').write(content)
print(f"Done! File size: {len(content)} bytes")
