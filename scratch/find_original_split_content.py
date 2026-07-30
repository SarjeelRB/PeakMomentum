import os
import json

brain_dir = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain"
found = False

for root, dirs, files in os.walk(brain_dir):
    if "transcript_full.jsonl" in files:
        log_path = os.path.join(root, "transcript_full.jsonl")
        try:
            with open(log_path, 'r', encoding='utf-8') as f:
                for line_num, line in enumerate(f):
                    data = json.loads(line)
                    if 'tool_calls' in data:
                        for tc in data['tool_calls']:
                            if tc.get('name') == 'write_to_file':
                                args = tc.get('args', {})
                                tf = args.get('TargetFile', '').lower()
                                if 'app.html' in tf and not 'scratch' in tf:
                                    content = args.get('CodeContent', '')
                                    if 'Promise.all' in content and 'app-shell' in content:
                                        print(f"FOUND MATCH in {os.path.basename(os.path.dirname(os.path.dirname(root)))} at step {data.get('step_index')}")
                                        with open("scratch/original_shell.html", "w", encoding="utf-8") as out:
                                            out.write(content)
                                        print("Wrote scratch/original_shell.html!")
                                        found = True
                                        break
        except Exception as e:
            pass

if not found:
    print("No matching app.html write found")
