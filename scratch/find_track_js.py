import json
import re

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"

with open(transcript_path, 'r', encoding='utf-8') as f:
    for line_idx, line in enumerate(f):
        # We search for TRACK, and either "addPerson" or "closeDetail" or "init:" or "tracked"
        if "TRACK" in line and ("addPerson" in line or "closeDetail" in line or "trackedPeople" in line):
            try:
                data = json.loads(line)
                step = data.get("step_index")
                print(f"Step {step} (line {line_idx}) contains TRACK + addPerson/closeDetail")
                # Look for JS-like strings in content or tool calls
                content = data.get("content", "")
                tool_calls = data.get("tool_calls", [])
                
                # Check tool calls
                for tc in tool_calls:
                    args = tc.get("args", {})
                    args_str = json.dumps(args)
                    if "TRACK" in args_str:
                        # Print keys and check where it is
                        for k, v in args.items():
                            v_str = str(v)
                            if "TRACK" in v_str and ("function" in v_str or "addPerson" in v_str):
                                print(f"  -> Found in tool call '{tc.get('name')}', arg '{k}' (len={len(v_str)})")
                                # Save to a file
                                with open(f"scratch/found_step_{step}_{k}.js", "w", encoding="utf-8") as out_js:
                                    out_js.write(v_str)
                                print(f"     Saved to scratch/found_step_{step}_{k}.js")
                
                # Check content
                if content and "TRACK" in content:
                    print(f"  -> Found in content (len={len(content)})")
                    if "function" in content or "addPerson" in content:
                        with open(f"scratch/found_step_{step}_content.js", "w", encoding="utf-8") as out_js:
                            out_js.write(content)
                        print(f"     Saved to scratch/found_step_{step}_content.js")
            except Exception as e:
                print(f"Error parsing line {line_idx}: {e}")
