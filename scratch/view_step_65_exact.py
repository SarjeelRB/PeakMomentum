import json

log_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\80f5cbf6-ad8e-41e1-9c71-0c7ac996ab4a\.system_generated\logs\transcript.jsonl"
with open(log_path, 'r', encoding='utf-8') as f:
    for line in f:
        data = json.loads(line)
        if 'app.html' in str(data):
            print(f"Step {data.get('step_index')} (type: {data.get('type')}) matches!")
