with open("scratch/clean_original_app.html", "r", encoding="utf-8") as f:
    for i, line in enumerate(f):
        if "<script" in line:
            print(f"Line {i+1}: {line.strip()[:100]}")
