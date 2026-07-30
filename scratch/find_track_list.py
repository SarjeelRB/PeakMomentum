with open("scratch/dumped_lines.txt", "r", encoding="utf-8") as f:
    text = f.read()

import re

# Find occurrences of track-people-list
matches = re.finditer(r'track-people-list', text)
seen = set()
for m in matches:
    start = max(0, m.start() - 500)
    end = min(len(text), m.end() + 1500)
    context = text[start:end]
    summary = context[:100] + "..." + context[-100:]
    if summary not in seen:
        seen.add(summary)
        print("="*80)
        print(context)
        print("="*80)
