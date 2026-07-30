import json
import re

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"

with open(transcript_path, 'r', encoding='utf-8') as f:
    for idx, line in enumerate(f):
        if "TRACK" in line and "function" in line:
            # check if it contains JS keywords like addPerson or closeDetail or trackedPeople
            if any(k in line for k in ["addPerson", "closeDetail", "trackedPeople", "track-people-list"]):
                try:
                    data = json.loads(line)
                    step = data.get("step_index")
                    print(f"Match at step {step} (line {idx})")
                    # Check where it is
                    for key in ["content", "tool_calls"]:
                        val = data.get(key)
                        if val:
                            val_str = json.dumps(val)
                            print(f"  -> key '{key}' length: {len(val_str)}")
                            # print parts of it to see if it is the JS code
                            # search for addPerson
                            pos = val_str.find("addPerson")
                            if pos != -1:
                                print("Context around addPerson:")
                                print(val_str[max(0, pos-300):min(len(val_str), pos+1200)])
                except Exception as e:
                    print(f"Error parsing line {idx}: {e}")
