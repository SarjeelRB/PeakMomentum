import json

log_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"

with open(log_path, 'r', encoding='utf-8') as f:
    for line_num, line in enumerate(f):
        if 's-tracking' in line:
            try:
                obj = json.loads(line)
                print(f"Line {line_num}: Step {obj.get('step_index')}, Source {obj.get('source')}, Type {obj.get('type')}")
                content = obj.get('content', '')
                if 'id="s-tracking"' in content or 's-tracking' in content:
                    print("CONTENT FOUND:")
                    print(content)
                    print("-" * 50)
            except Exception as e:
                print(f"Error parsing line {line_num}: {e}")
