import os

brain_dir = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\80f5cbf6-ad8e-41e1-9c71-0c7ac996ab4a"
for f in os.listdir(brain_dir):
    if f.endswith('.png'):
        path = os.path.join(brain_dir, f)
        print(f"{f}: {os.path.getsize(path)} bytes")
