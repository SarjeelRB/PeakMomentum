with open("scratch/clean_original_app.html", "r", encoding="utf-8") as f:
    for i, line in enumerate(f):
        if "<body" in line:
            print(f"Line {i+1}: {line.strip()}")
        if "</head>" in line:
            print(f"Line {i+1} (end head): {line.strip()}")
