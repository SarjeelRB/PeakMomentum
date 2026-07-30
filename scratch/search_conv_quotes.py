import json
import os

log_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\722dd10d-c424-436b-9a3a-ab887b3d8e6d\.system_generated\logs\transcript.jsonl"

with open(log_path, 'r', encoding='utf-8') as f:
    for line in f:
        data = json.loads(line)
        if data.get('source') == 'USER_EXPLICIT' or data.get('type') == 'USER_INPUT':
            content = data.get('content', '')
            if 'quote' in content.lower():
                print(f"Step {data.get('step_index')}: {content[:300]}...")
