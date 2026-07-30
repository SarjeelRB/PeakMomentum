import json

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"

with open(transcript_path, 'r', encoding='utf-8') as f:
    first_line = f.readline()
    try:
        data = json.loads(first_line)
        print(json.dumps(data, indent=2))
    except Exception as e:
        print("Error:", e)
