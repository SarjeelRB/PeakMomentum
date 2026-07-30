import json
import re

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"

with open(transcript_path, 'r', encoding='utf-8') as f:
    for idx, line in enumerate(f):
        try:
            data = json.loads(line)
        except Exception as e:
            continue
        
        step_index = data.get("step_index")
        tool_calls = data.get("tool_calls", [])
        for tc in tool_calls:
            if tc.get("name") == "view_file":
                args = tc.get("args", {})
                if isinstance(args, dict) and "app.html" in args.get("AbsolutePath", ""):
                    print(f"Step {step_index} | view_file: lines {args.get('StartLine')} to {args.get('EndLine')}")
        
        # Also log if the response contains app.html lines
        type_ = data.get("type")
        if type_ == "VIEW_FILE":
            content = data.get("content", "")
            if "File Path:" in content and "app.html" in content:
                # Extract line range from content
                lines_match = re.search(r'Showing lines (\d+) to (\d+)', content)
                range_str = f"lines {lines_match.group(1)} to {lines_match.group(2)}" if lines_match else "unknown"
                print(f"Step {step_index} | VIEW_FILE response: {range_str} (len={len(content)})")
