import os
import json

brain_dir = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain"
for root, dirs, files in os.walk(brain_dir):
    if "transcript.jsonl" in files:
        log_path = os.path.join(root, "transcript.jsonl")
        try:
            with open(log_path, 'r', encoding='utf-8') as f:
                for line in f:
                    data = json.loads(line)
                    if data.get('source') == 'MODEL':
                        for call in data.get('tool_calls', []):
                            if call.get('name') == 'write_to_file' or call.get('name') == 'replace_file_content':
                                args = call.get('args', {})
                                target = args.get('TargetFile', '')
                                if 'app.html' in target:
                                    print(f"Conv: {os.path.basename(os.path.dirname(os.path.dirname(root)))} | Step {data.get('step_index')} | Target: {target}")
        except Exception as e:
            pass
