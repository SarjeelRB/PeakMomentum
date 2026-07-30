import json

log_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\80f5cbf6-ad8e-41e1-9c71-0c7ac996ab4a\.system_generated\logs\transcript_full.jsonl"
with open(log_path, 'r', encoding='utf-8') as f:
    for i in range(10):
        line = f.readline()
        if not line:
            break
        data = json.loads(line)
        print(f"Line {i}: Step {data.get('step_index')} | Source: {data.get('source')} | Type: {data.get('type')}")
