import json

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"

keywords = ["addPerson", "closeDetail", "trackedPeople", "tracked-people-list", "localStorage"]

with open(transcript_path, 'r', encoding='utf-8') as f:
    for idx, line in enumerate(f):
        # check if any keyword is in the line (case sensitive)
        found_kws = [kw for kw in keywords if kw in line]
        if found_kws:
            try:
                data = json.loads(line)
                step = data.get("step_index")
                print(f"Step {step} (index {idx}) matches: {found_kws}")
                
                # Check tool calls
                tool_calls = data.get("tool_calls", [])
                for tc in tool_calls:
                    args = tc.get("args", {})
                    args_str = json.dumps(args)
                    for kw in found_kws:
                        if kw in args_str:
                            print(f"  -> Tool call '{tc.get('name')}' contains '{kw}'")
                
                # Check content preview
                content = data.get("content", "")
                if content:
                    for kw in found_kws:
                        if kw in content:
                            pos = content.find(kw)
                            print(f"  -> Content contains '{kw}' at pos {pos}:")
                            print(content[max(0, pos-200):min(len(content), pos+800)])
                            print("  " + "-"*40)
            except Exception as e:
                print(f"Error parsing line {idx}: {e}")
