import json

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"
out_path = r"c:\Users\SARJEEL\Desktop\PeakMomentum\scratch\js_track_object.txt"

# Search for any line in transcript.jsonl that has TRACK = { or closeDetail in a code block or script
with open(transcript_path, 'r', encoding='utf-8') as f:
    for idx, line in enumerate(f):
        if "closeDetail" in line:
            # check if it contains TRACK definition
            if "addPerson" in line and "localStorage" in line and ("var TRACK =" in line or "const TRACK =" in line or "window.TRACK" in line or "TRACK =" in line):
                try:
                    data = json.loads(line)
                    step = data.get("step_index")
                    if step is not None and step < 400:
                        print(f"Found TRACK definition at step {step} (line {idx})")
                        
                        # We write the full tool calls and content
                        with open(out_path, "w", encoding="utf-8") as out:
                            out.write(json.dumps(data, indent=2))
                        print(f"Saved step {step} JSON to scratch/js_track_object.txt")
                        break
                except Exception as e:
                    print(f"Error parsing line {idx}: {e}")
