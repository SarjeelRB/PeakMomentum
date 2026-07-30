import json

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"

with open(transcript_path, 'r', encoding='utf-8') as f:
    for idx, line in enumerate(f):
        if "s-tracking" in line:
            try:
                data = json.loads(line)
                step = data.get("step_index")
                type_ = data.get("type")
                source = data.get("source")
                print(f"First occurrence: Step {step} (transcript line {idx}), Type: {type_}, Source: {source}")
                # print where it is
                for key in ["content", "tool_calls"]:
                    val = data.get(key)
                    if val:
                        val_str = json.dumps(val)
                        if "s-tracking" in val_str:
                            print(f"  Found in key '{key}':")
                            pos = val_str.find("s-tracking")
                            print(val_str[max(0, pos-100):min(len(val_str), pos+500)])
                break
            except Exception as e:
                print(f"Error parsing line {idx}: {e}")
                break
