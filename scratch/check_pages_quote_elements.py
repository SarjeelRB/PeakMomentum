import os

pages_dir = 'pages'
mappings = {
    'habits.html': 'daily-quote-text',
    'performance.html': 'progress-quote-text',
    'focus.html': 'focus-quote-text',
    'coach.html': 'coach-quote-text',
    'journal.html': 'journal-quote-text',
    'breathing.html': 'breathing-quote-text',
    'add.html': 'add-quote-text',
    'achievements.html': 'achievements-quote-text',
    'settings.html': 'settings-quote-text',
    'tracking.html': 'tracking-quote-text'
}

for filename, elem_id in mappings.items():
    filepath = os.path.join(pages_dir, filename)
    if not os.path.exists(filepath):
        print(f"File {filepath} DOES NOT EXIST!")
        continue
    with open(filepath, 'r', encoding='utf-8', errors='ignore') as f:
        html = f.read()
    if elem_id in html:
        print(f"File {filename} contains element '{elem_id}': YES")
    else:
        print(f"File {filename} contains element '{elem_id}': NO (WARNING!)")
