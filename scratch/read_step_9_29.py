import json

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"

with open(transcript_path, 'r', encoding='utf-8') as f:
    for idx, line in enumerate(f):
        try:
            data = json.loads(line)
        except Exception as e:
            continue
        
        step_index = data.get("step_index")
        if step_index in [8, 9, 28, 29]:
            print(f"=== STEP {step_index} ===")
            print(f"Type: {data.get('type')}")
            # Print tool calls
            tool_calls = data.get("tool_calls", [])
            for tc in tool_calls:
                print(f"Tool Call: {tc.get('name')} args: {json.dumps(tc.get('args'))}")
            
            # Print first 200 chars of content
            content = data.get("content", "")
            print(f"Content length: {len(content)}")
            if len(content) > 0:
                print("Content preview:")
                print(content[:500])
                print("...")
                # Write to a file if it contains s-tracking
                if "s-tracking" in content:
                    print("  --> Contains s-tracking!")
                    with open(f"scratch/step_{step_index}_content.txt", "w", encoding="utf-8") as out:
                        out.write(content)
                    print(f"  --> Saved full content to scratch/step_{step_index}_content.txt")
