with open('js/app.js', 'r', encoding='utf-8', errors='ignore') as f:
    lines = f.readlines()

for i, line in enumerate(lines):
    if 'DOMContentLoaded' in line:
        print(f"{i+1}: {line.strip()}")
