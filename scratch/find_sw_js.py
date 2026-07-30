import json

log_path = r'C:\Users\SARJEEL\AppData\Roaming\Code\User\History' # wait, no, transcript log path:
log_path = r'C:\Users\SARJEEL\.gemini\antigravity-ide\brain\0714f709-8470-4515-b593-f8e0b41ff6cc\.system_generated\logs\transcript.jsonl'
with open(log_path, 'r', encoding='utf-8') as f:
    for i, line in enumerate(f):
        data = json.loads(line)
        content = data.get('content', '')
        if 'sw.js' in content and 'File Path:' in content:
            print(f"Line {i}: Found sw.js content")
            with open(r'c:\Users\SARJEEL\Desktop\PeakMomentum\scratch\found_sw_' + str(i) + '_content.js', 'w', encoding='utf-8') as out:
                out.write(content)
