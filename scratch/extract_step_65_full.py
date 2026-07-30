import json
import os

log_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\80f5cbf6-ad8e-41e1-9c71-0c7ac996ab4a\.system_generated\logs\transcript_full.jsonl"
if not os.path.exists(log_path):
    print("transcript_full.jsonl does not exist at:", log_path)
else:
    print("File exists, size:", os.path.getsize(log_path))
    with open(log_path, 'r', encoding='utf-8') as f:
        for line_num, line in enumerate(f):
            try:
                data = json.loads(line)
                if data.get('step_index') == 65:
                    print(f"Line {line_num}: Found step 65!")
                    tc = data.get('tool_calls', [])
                    if tc:
                        print("Tool name:", tc[0].get('name'))
                        code = tc[0]['args']['CodeContent']
                        # Write raw CodeContent to scratch/original_shell.html
                        with open("scratch/original_shell.html", "w", encoding="utf-8") as out:
                            out.write(code)
                        print("Wrote scratch/original_shell.html, lines:", len(code.splitlines()))
                    else:
                        print("No tool calls in step 65 full log")
                    break
            except Exception as e:
                print(f"Error parsing line {line_num}: {e}")
