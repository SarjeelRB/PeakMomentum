import os
import json
import time

history_dir = os.path.expandvars(r'%APPDATA%\Code\User\History')
print(f"Checking history dir: {history_dir}")

if not os.path.exists(history_dir):
    print("History dir does not exist.")
else:
    subdirs = os.listdir(history_dir)
    print(f"Found {len(subdirs)} folders in local history.")
    
    matches = []
    for subdir in subdirs:
        sub_path = os.path.join(history_dir, subdir)
        if os.path.isdir(sub_path):
            entries_path = os.path.join(sub_path, 'entries.json')
            if os.path.exists(entries_path):
                try:
                    with open(entries_path, 'r', encoding='utf-8') as f:
                        data = json.load(f)
                    resource = data.get('resource', '')
                    if 'peakmomentum' in resource.lower():
                        print(f"Folder {subdir}: Resource = {resource}")
                        for entry in data.get('entries', []):
                            entry_file = os.path.join(sub_path, entry['id'])
                            mtime = os.path.getmtime(entry_file)
                            mtime_str = time.strftime('%Y-%m-%d %H:%M:%S', time.localtime(mtime))
                            print(f"  - Entry {entry['id']} saved at {mtime_str}")
                            matches.append({
                                'resource': resource,
                                'folder': sub_path,
                                'entry_id': entry['id'],
                                'mtime': mtime,
                                'mtime_str': mtime_str
                            })
                except Exception as e:
                    pass
    
    with open(r'c:\Users\SARJEEL\Desktop\PeakMomentum\scratch\vscode_history_matches.json', 'w', encoding='utf-8') as out:
        json.dump(matches, out, indent=2)
    print("Search completed.")
