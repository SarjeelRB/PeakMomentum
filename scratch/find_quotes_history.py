import json
import os

conversation_ids = [
    "80f5cbf6-ad8e-41e1-9c71-0c7ac996ab4a",
    "217224cf-200c-4acf-b783-2118b3b3f6b8"
]

for cid in conversation_ids:
    log_path = f"C:\\Users\\SARJEEL\\.gemini\\antigravity-ide\\brain\\{cid}\\.system_generated\\logs\\transcript.jsonl"
    if not os.path.exists(log_path):
        continue
    print(f"--- Search in Conversation {cid} ---")
    with open(log_path, 'r', encoding='utf-8') as f:
        for i, line in enumerate(f):
            try:
                data = json.loads(line)
                if data.get('source') == 'USER_EXPLICIT' or data.get('type') == 'USER_INPUT':
                    content = data.get('content', '')
                    if 'quote' in content.lower():
                        print(f"Step {data.get('step_index')}: {content}")
            except Exception as e:
                pass
