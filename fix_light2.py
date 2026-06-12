content = open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', encoding='utf-8').read()

FIX = """<style>
/* ===== DEFINITIVE NAV + SHIELD FIXES (LIGHT THEME ONLY) ===== */

/* NAV: Override hardcoded Tailwind bg on inactive nav buttons (all themes) */
button.nav-a { background-color: transparent !important; }
button.nav-a.active { background-color: #262626 !important; color: #ff906a !important; }
button.nav-a:not(.active) { color: #adaaaa !important; }

/* LIGHT THEME NAV: Keep it dark so icons/text always visible */
html[data-theme="light"] nav {
  background: rgba(22, 22, 22, 0.97) !important;
}
html[data-theme="light"] button.nav-a:not(.active) {
  color: #888888 !important;
}
html[data-theme="light"] button.nav-a.active {
  background-color: rgba(201, 79, 32, 0.18) !important;
  color: #ff906a !important;
}

/* LIGHT THEME SHIELD ROWS: Light bg + dark text so app names visible */
html[data-theme="light"] .shield-app-row {
  background-color: #e8e5e5 !important;
}
html[data-theme="light"] .shield-app-row .font-bold,
html[data-theme="light"] .shield-app-row .text-sm {
  color: #1a1a1a !important;
}
html[data-theme="light"] .shield-app-row .text-on-surface-variant,
html[data-theme="light"] .shield-app-row div[class*="text-[11px]"] {
  color: #6b6868 !important;
}
</style>"""

content = content.replace('</head>', FIX + '\n</head>', 1)
open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', 'w', encoding='utf-8').write(content)
print("Done! Definitive fix applied.")
