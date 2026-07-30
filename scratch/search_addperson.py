import json

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"

with open(transcript_path, 'r', encoding='utf-8') as f:
    for idx, line in enumerate(f):
        if "addPerson" in line:
            try:
                data = json.loads(line)
                step = data.get("step_index")
                type_ = data.get("type")
                print(f"Step {step} (line {idx}) | Type: {type_} | Len: {len(line)}")
            except Exception as e:
                print(f"Error parsing line {idx}: {e}")
