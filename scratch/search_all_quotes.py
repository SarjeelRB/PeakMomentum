with open('js/app.js', 'r', encoding='utf-8', errors='ignore') as f:
    content = f.read()

import re
matches = re.findall(r'(\w*QUOTES\w*)', content)
print("Matching quote variables in js/app.js:", set(matches))

# Let's also print lines containing _QUOTES
lines = content.splitlines()
for i, line in enumerate(lines):
    if '_QUOTES' in line or 'quote' in line:
        if 'function' in line or 'var ' in line or 'const ' in line:
            print(f"{i+1}: {line.strip()}")
