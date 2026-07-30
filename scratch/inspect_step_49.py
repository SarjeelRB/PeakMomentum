import json

log_path = r'C:\Users\SARJEEL\.gemini\antigravity-ide\brain\0714f709-8470-4515-b593-f8e0b41ff6cc\.system_generated\logs\transcript.jsonl'
with open(log_path, 'r', encoding='utf-8') as f:
    for i, line in enumerate(f):
        if i == 11:
            data = json.loads(line)
            with open(r'c:\Users\SARJEEL\Desktop\PeakMomentum\scratch\step_49_details.txt', 'w', encoding='utf-8') as out:
                out.write(json.dumps(data, indent=2))
            print("Successfully dumped step 11 details.")
            break
