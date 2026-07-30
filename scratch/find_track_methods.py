with open("scratch/dumped_lines.txt", "r", encoding="utf-8") as f:
    text = f.read()

import re

# Find occurrences of TRACK with a few words around it
# we want to see where TRACK is initialized or defined
matches = re.finditer(r'\bTRACK\b', text)
seen_contexts = set()

print("Occurrences of TRACK:")
for idx, m in enumerate(matches):
    start = max(0, m.start() - 200)
    end = min(len(text), m.end() + 500)
    context = text[start:end]
    # filter out duplicate context outputs to keep it concise
    summary = context[:100] + "..." + context[-100:]
    if summary not in seen_contexts:
        seen_contexts.add(summary)
        print(f"\n--- MATCH {idx} ---")
        print(context)
