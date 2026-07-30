import json

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"
out_path = r"c:\Users\SARJEEL\Desktop\PeakMomentum\scratch\track_js_extracted.txt"

keywords = ["addPerson", "closeDetail", "trackedPeople", "localStorage", "TRACK"]

with open(transcript_path, 'r', encoding='utf-8') as f, open(out_path, 'w', encoding='utf-8') as out:
    for idx, line in enumerate(f):
        found = False
        for kw in keywords:
            if kw in line:
                found = True
                break
        if found:
            try:
                data = json.loads(line)
                step = data.get("step_index")
                out.write(f"\n\n{'='*100}\nINDEX {idx} | STEP {step} | TYPE {data.get('type')}\n{'='*100}\n")
                
                # Check tool calls
                tool_calls = data.get("tool_calls", [])
                for tc in tool_calls:
                    out.write(f"TOOL CALL: {tc.get('name')}\n")
                    out.write(json.dumps(tc.get("args"), indent=2) + "\n")
                
                # Check content
                content = data.get("content", "")
                if content:
                    out.write("CONTENT:\n")
                    out.write(content + "\n")
            except Exception as e:
                out.write(f"Error parsing line {idx}: {e}\n")
                out.write(line + "\n")

print("Done extracting!")
