with open('js/app.js', 'r', encoding='utf-8', errors='ignore') as f:
    lines = f.readlines()

terms = ['daily-quote-text', 'loadAIQuote']
for term in terms:
    print(f"\n--- Occurrences of '{term}' ---")
    for i, line in enumerate(lines):
        if term.lower() in line.lower():
            print(f"{i+1}: {line.strip()}")
