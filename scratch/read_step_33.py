import json

log_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\722dd10d-c424-436b-9a3a-ab887b3d8e6d\.system_generated\logs\transcript_full.jsonl"

with open(log_path, 'r', encoding='utf-8') as f:
    for line in f:
        data = json.loads(line)
        if data.get('step_index') == 33:
            with open("scratch/step_33_content.txt", "w", encoding="utf-8") as out:
                out.write(data.get('content'))
            print("Successfully written to scratch/step_33_content.txt")
            break
