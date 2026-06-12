content = open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', encoding='utf-8').read()

# One targeted fix: timer text dark ONLY in light theme, nothing else touched
FIX = """<style>
/* Fix: Focus Timer time display invisible on Light theme */
[data-theme="light"] #timer-display {
  color: #1a1a1a !important;
}
</style>"""

# Inject right before </head>
content = content.replace('</head>', FIX + '\n</head>', 1)

open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', 'w', encoding='utf-8').write(content)
print("Done! Timer color fix applied for Light theme only.")
