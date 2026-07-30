import json
import re

log_path = r'C:\Users\SARJEEL\.gemini\antigravity-ide\brain\0714f709-8470-4515-b593-f8e0b41ff6cc\.system_generated\logs\transcript.jsonl'

# 1. Extract app.html
print("Extracting app.html...")
app_lines = {}
with open(log_path, 'r', encoding='utf-8') as f:
    for i, line in enumerate(f):
        if i in [12, 24]:
            data = json.loads(line)
            content = data.get('content', '')
            for l in content.split('\n'):
                m = re.match(r'^\s*(\d+):\s?(.*)', l)
                if m:
                    line_num = int(m.group(1))
                    line_content = m.group(2)
                    app_lines[line_num] = line_content

sorted_app = [app_lines[k] for k in sorted(app_lines.keys())]
app_code = '\n'.join(sorted_app)
with open(r'c:\Users\SARJEEL\Desktop\PeakMomentum\app.html', 'w', encoding='utf-8') as out:
    out.write(app_code)
print(f"Restored app.html with {len(sorted_app)} lines.")

# 2. Extract qrcode.html
print("Extracting qrcode.html...")
qr_lines = {}
with open(log_path, 'r', encoding='utf-8') as f:
    for i, line in enumerate(f):
        if i == 18:
            data = json.loads(line)
            content = data.get('content', '')
            for l in content.split('\n'):
                m = re.match(r'^\s*(\d+):\s?(.*)', l)
                if m:
                    line_num = int(m.group(1))
                    line_content = m.group(2)
                    qr_lines[line_num] = line_content

sorted_qr = [qr_lines[k] for k in sorted(qr_lines.keys())]
qr_code = '\n'.join(sorted_qr)
with open(r'c:\Users\SARJEEL\Desktop\PeakMomentum\qrcode.html', 'w', encoding='utf-8') as out:
    out.write(qr_code)
print(f"Restored qrcode.html with {len(sorted_qr)} lines.")

# 3. Extract sw.js
print("Extracting sw.js...")
sw_lines = {}
with open(log_path, 'r', encoding='utf-8') as f:
    for i, line in enumerate(f):
        if i == 43:
            data = json.loads(line)
            content = data.get('content', '')
            for l in content.split('\n'):
                m = re.match(r'^\s*(\d+):\s?(.*)', l)
                if m:
                    line_num = int(m.group(1))
                    line_content = m.group(2)
                    sw_lines[line_num] = line_content

sorted_sw = [sw_lines[k] for k in sorted(sw_lines.keys())]
sw_code = '\n'.join(sorted_sw)
with open(r'c:\Users\SARJEEL\Desktop\PeakMomentum\sw.js', 'w', encoding='utf-8') as out:
    out.write(sw_code)
print(f"Restored sw.js with {len(sorted_sw)} lines.")
