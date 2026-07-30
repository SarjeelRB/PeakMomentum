import os
import json

brain_dir = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain"
if not os.path.exists(brain_dir):
    print("Brain dir does not exist")
else:
    for root, dirs, files in os.walk(brain_dir):
        if "transcript.jsonl" in files:
            log_path = os.path.join(root, "transcript.jsonl")
            try:
                with open(log_path, 'r', encoding='utf-8') as f:
                    for i, line in enumerate(f):
                        data = json.loads(line)
                        if data.get('source') == 'USER_EXPLICIT' or data.get('type') == 'USER_INPUT':
                            content = data.get('content', '')
                            if 'quote' in content.lower():
                                print(f"Conv: {os.path.basename(os.path.dirname(os.path.dirname(root)))} | Step {data.get('step_index')}: {content}")
            except Exception as e:
                pass
