import os
import json

brain_dir = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain"

for root, dirs, files in os.walk(brain_dir):
    for f in files:
        if f.endswith("jsonl"):
            log_path = os.path.join(root, f)
            try:
                with open(log_path, 'r', encoding='utf-8') as file:
                    for line in file:
                        data = json.loads(line)
                        if 'tool_calls' in data:
                            for tc in data['tool_calls']:
                                args = tc.get('args', {})
                                tf = args.get('TargetFile', '')
                                if 'app.html' in tf:
                                    print(f"File: {f} | Conv: {os.path.basename(os.path.dirname(os.path.dirname(root)))} | Step: {data.get('step_index')} | Tool: {tc.get('name')}")
            except Exception as e:
                pass
