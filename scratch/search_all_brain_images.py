import os
import re

brain_dir = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain"
for root, dirs, files in os.walk(brain_dir):
    for f in files:
        if f.endswith('.md'):
            path = os.path.join(root, f)
            try:
                with open(path, 'r', encoding='utf-8', errors='ignore') as file:
                    content = file.read()
                images = re.findall(r'!\[.*?\]\((.*?)\)', content)
                if images:
                    print(f"File {os.path.relpath(path, brain_dir)} contains images:")
                    for img in images:
                        print(f"  {img}")
            except Exception as e:
                pass
