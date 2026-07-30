import json
import os

log_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\80f5cbf6-ad8e-41e1-9c71-0c7ac996ab4a\.system_generated\logs\transcript_full.jsonl"
with open(log_path, 'r', encoding='utf-8') as f:
    for i, line in enumerate(f):
        data = json.loads(line)
        if 'tool_calls' in data:
            for tc in data['tool_calls']:
                tname = tc.get('name')
                if tname in ['write_to_file', 'replace_file_content']:
                    args = tc.get('args', {})
                    tf = args.get('TargetFile', '').lower()
                    if 'app.html' in tf and not tf.endswith('.py') and not tf.endswith('.txt') and not 'scratch' in tf:
                        print(f"Found match at step {data.get('step_index')} (Tool: {tname}) (Target: {tf})")
                        content = args.get('CodeContent', '') or args.get('ReplacementContent', '')
                        with open("scratch/recovered_shell_app.html", "w", encoding="utf-8") as out:
                            out.write(content)
                        print(f"Wrote scratch/recovered_shell_app.html (lines: {len(content.splitlines())})")
