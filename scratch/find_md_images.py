import os
import re

artifact_dir = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\80f5cbf6-ad8e-41e1-9c71-0c7ac996ab4a"
for f in os.listdir(artifact_dir):
    if f.endswith('.md'):
        path = os.path.join(artifact_dir, f)
        with open(path, 'r', encoding='utf-8', errors='ignore') as file:
            content = file.read()
        images = re.findall(r'!\[.*?\]\((.*?)\)', content)
        if images:
            print(f"File {f} contains images:")
            for img in images:
                print(f"  {img}")
