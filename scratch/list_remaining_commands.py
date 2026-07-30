import json

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"

with open(transcript_path, 'r', encoding='utf-8') as f:
    for idx, line in enumerate(f):
        try:
            data = json.loads(line)
        except Exception as e:
            continue
            
        step = data.get("step_index")
        if step is not None and step > 200:
            tool_calls = data.get("tool_calls", [])
            for tc in tool_calls:
                args = tc.get("args", {})
                print(f"Step {step} | Tool: {tc.get('name')} | Cwd: {args.get('Cwd')}")
                if "CommandLine" in args:
                    print(f"  Cmd: {args['CommandLine']}")
                elif "AbsolutePath" in args:
                    print(f"  Path: {args['AbsolutePath']} (Start={args.get('StartLine')}, End={args.get('EndLine')})")
