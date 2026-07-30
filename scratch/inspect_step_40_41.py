import json

log_path = r'C:\Users\SARJEEL\.gemini\antigravity-ide\brain\0714f709-8470-4515-b593-f8e0b41ff6cc\.system_generated\logs\transcript.jsonl'
with open(log_path, 'r', encoding='utf-8') as f:
    for i, line in enumerate(f):
        if 40 <= i <= 50:
            data = json.loads(line)
            content_start = data.get('content', '')[:120].replace('\n', ' ')
            print(f"Line {i}: Source={data.get('source')}, Type={data.get('type')}, Content={content_start}")
            # If it is the system response for git diff, print some details
            if 'git diff' in content_start or 'diff --git' in content_start:
                print(f"  --> Full length of content: {len(data.get('content', ''))}")
