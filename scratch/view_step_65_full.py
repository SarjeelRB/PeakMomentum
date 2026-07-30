import json

log_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\80f5cbf6-ad8e-41e1-9c71-0c7ac996ab4a\.system_generated\logs\transcript_full.jsonl"
with open(log_path, 'r', encoding='utf-8') as f:
    for line in f:
        data = json.loads(line)
        if data.get('step_index') == 65:
            for tc in data.get('tool_calls', []):
                if tc.get('name') == 'write_to_file' and 'app.html' in tc.get('args', {}).get('TargetFile', ''):
                    content = tc['args']['CodeContent']
                    with open("scratch/recovered_shell_app.html", "w", encoding="utf-8") as out:
                        out.write(content)
                    print("Successfully wrote scratch/recovered_shell_app.html!")
            break
