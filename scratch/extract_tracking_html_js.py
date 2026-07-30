import json
import re

transcript_path = r"C:\Users\SARJEEL\.gemini\antigravity-ide\brain\45b1c4bf-a478-4a59-ae17-af3b50200376\.system_generated\logs\transcript.jsonl"
output_path = r"c:\Users\SARJEEL\Desktop\PeakMomentum\scratch\extracted.txt"

with open(transcript_path, 'r', encoding='utf-8') as f, open(output_path, 'w', encoding='utf-8') as out:
    for line_idx, line in enumerate(f):
        if "s-tracking" in line or "TRACK =" in line or "track-detail-overlay" in line:
            out.write(f"\n\n{'='*80}\nLINE {line_idx}\n{'='*80}\n")
            try:
                data = json.loads(line)
                out.write(json.dumps(data, indent=2))
            except Exception as e:
                out.write(f"Raw line: {line[:5000]}...\n")
                out.write(f"Error parsing: {e}\n")

print("Done! Extracted content written to scratch/extracted.txt")
