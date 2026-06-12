content = open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', encoding='utf-8').read()

FIX = """<style>
/* ===== LIGHT THEME ONLY FIXES ===== */

/* 1. Nav bar — keep it dark so active state is always visible */
[data-theme="light"] nav {
  background: rgba(30,30,30,0.96) !important;
}

/* 2. Nav labels — inactive items readable on dark nav */
[data-theme="light"] .nav-a {
  color: #aaaaaa !important;
}

/* 3. Nav active item — clear orange highlight */
[data-theme="light"] .nav-a.active {
  color: #ff906a !important;
  background: rgba(255,144,106,0.18) !important;
}

/* 4. Shield app rows — light bg + dark text so names are visible */
[data-theme="light"] .shield-app-row {
  background: #ece9e9 !important;
}
[data-theme="light"] .shield-app-row .font-bold {
  color: #1a1a1a !important;
}
[data-theme="light"] .shield-app-row .text-\\[11px\\] {
  color: #6b6868 !important;
}
[data-theme="light"] .shield-app-row .text-red-400 {
  color: #dc2626 !important;
}
</style>"""

content = content.replace('</head>', FIX + '\n</head>', 1)

open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', 'w', encoding='utf-8').write(content)
print("Done! Nav + Shield app row fixes applied for Light theme only.")
