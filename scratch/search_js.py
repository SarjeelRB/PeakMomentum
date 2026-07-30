with open('js/app.js', 'r', encoding='utf-8', errors='ignore') as f:
    content = f.read()

# Let's search for some terms
terms = ['quote', 'navigate', 'loadAIQuote', 'daily-quote-text']
for term in terms:
    count = content.lower().count(term.lower())
    print(f"Term '{term}': {count} occurrences")
