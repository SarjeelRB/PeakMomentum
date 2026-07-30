import json

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"

with open(transcript_path, 'r', encoding='utf-8') as f:
    for line in f:
        try:
            data = json.loads(line)
        except Exception as e:
            continue
        
        step_index = data.get("step_index")
        tool_calls = data.get("tool_calls", [])
        if not tool_calls:
            continue
            
        for tc in tool_calls:
            name = tc.get("name")
            args = tc.get("args", {})
            if not isinstance(args, dict):
                continue
            
            args_str = json.dumps(args)
            if "s-tracking" in args_str and ("replace_file_content" in name or "write" in name or "multi_replace_file_content" in name):
                print("="*80)
                print(f"STEP INDEX: {step_index} | TOOL: {name}")
                print("="*80)
                
                # Check for replace_file_content or write_to_file args
                if "ReplacementContent" in args:
                    print("--- ReplacementContent ---")
                    print(args["ReplacementContent"])
                elif "CodeContent" in args:
                    print("--- CodeContent ---")
                    print(args["CodeContent"])
                elif "ReplacementChunks" in args:
                    print("--- ReplacementChunks ---")
                    for idx, chunk in enumerate(args["ReplacementChunks"]):
                        print(f"Chunk {idx}:")
                        print(chunk.get("ReplacementContent"))
                else:
                    print(json.dumps(args, indent=2))
