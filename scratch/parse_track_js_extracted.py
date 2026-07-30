with open("scratch/track_js_extracted.txt", "r", encoding="utf-8") as f:
    text = f.read()

import re

# Let's search for any JS block or code that defines TRACK
# The prompt says: "The user had uncommitted changes in their workspace (a custom Tracking screen `s-tracking` and `TRACK` JavaScript logic) that were lost when checking out HEAD"
# Let's search for "TRACK" inside JS scripts or definitions.
# Let's find all INDEX sections
matches = re.finditer(r'INDEX \d+ \| STEP (\d+)', text)
for m in matches:
    step_num = m.group(1)
    # Check if this section contains TRACK or addPerson
    sec_start = m.start()
    # Find next section start or end of file
    next_sec = text.find('INDEX ', sec_start + 1)
    sec_end = next_sec if next_sec != -1 else len(text)
    
    sec_content = text[sec_start:sec_end]
    if "TRACK = {" in sec_content or "var TRACK" in sec_content or "const TRACK" in sec_content or "TRACK.addPerson" in sec_content:
        print(f"=== STEP {step_num} contains TRACK definition/calls ===")
        # Print a snippet
        print(sec_content[:1500])
        print("...")
        # Write to a specific file
        with open(f"scratch/step_{step_num}_track.js", "w", encoding="utf-8") as out_step:
            out_step.write(sec_content)
        print(f"Saved full step {step_num} content to scratch/step_{step_num}_track.js")
