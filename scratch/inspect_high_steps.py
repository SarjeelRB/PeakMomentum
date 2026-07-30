import os
import json

history_dir = os.path.expandvars(r'%APPDATA%\Code\User\History')
if os.path.exists(history_dir):
    subdirs = os.listdir(history_dir)
    count = 0
    for subdir in subdirs:
        sub_path = os.path.join(history_dir, subdir)
        if os.path.isdir(sub_path):
            entries_path = os.path.join(sub_path, 'entries.json')
            if os.path.exists(entries_path):
                with open(entries_path, 'r', encoding='utf-8') as f:
                    data = json.load(f)
                print(f"Folder: {subdir}, Resource = {data.get('resource')}")
                count += 1
                if count >= 10:
                    break
