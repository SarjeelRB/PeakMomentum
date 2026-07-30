import os
import json

history_dir = os.path.expandvars(r'%APPDATA%\Code\User\History')
if os.path.exists(history_dir):
    subdirs = os.listdir(history_dir)
    print(f"Listing all resources:")
    for subdir in subdirs:
        sub_path = os.path.join(history_dir, subdir)
        if os.path.isdir(sub_path):
            entries_path = os.path.join(sub_path, 'entries.json')
            if os.path.exists(entries_path):
                try:
                    with open(entries_path, 'r', encoding='utf-8') as f:
                        data = json.load(f)
                    print(f"- {data.get('resource')}")
                except:
                    pass
