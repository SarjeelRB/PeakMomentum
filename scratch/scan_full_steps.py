import json
import os

log_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\80f5cbf6-ad8e-41e1-9c71-0c7ac996ab4a\.system_generated\logs\transcript_full.jsonl"
with open(log_path, 'r', encoding='utf-8') as f:
    for line_num, line in enumerate(f):
        try:
            data = json.loads(line)
            if 'tool_calls' in data:
                for tc in data['tool_calls']:
                    if tc.get('name') == 'write_to_file':
                        args = tc.get('args', {})
                        tf = args.get('TargetFile', '')
                        if 'app.html' in tf:
                            print(f"Line {line_num} | Step {data.get('step_index')} matches app.html")
                            code = args.get('CodeContent', '')
                            with open("scratch/original_shell.html", "w", encoding="utf-8") as out:
                                out.write(code)
                            print("Wrote scratch/original_shell.html, lines:", len(code.splitlines()))
        except Exception as e:
            pass
