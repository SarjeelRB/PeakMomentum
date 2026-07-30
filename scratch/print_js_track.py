with open("scratch/dumped_lines.txt", "r", encoding="utf-8") as f:
    text = f.read()

import re

# Find occurrences of TRACK =
matches = [m.start() for m in re.finditer(r'TRACK\s*=\s*\{', text)]
print(f"Found {len(matches)} occurrences of 'TRACK = {{'")
for m in matches:
    print("-"*50)
    print(text[m:m+1500])
    print("-"*50)

# Find occurrences of s-tracking HTML
html_pos = text.find('id="s-tracking"')
if html_pos != -1:
    print("Found s-tracking HTML:")
    print(text[html_pos:html_pos+1500])
else:
    # Look for s-tracking without id=
    html_pos2 = text.find('s-tracking')
    print("Found s-tracking text at pos:", html_pos2)
    print(text[html_pos2:html_pos2+1000])
