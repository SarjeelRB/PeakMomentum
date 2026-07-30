with open("scratch/clean_original_app.html", "r", encoding="utf-8") as f:
    lines = f.readlines()
    for idx in range(4629, 4648):
        print(f"Line {idx+1}: {lines[idx].strip().encode('ascii', errors='replace').decode('ascii')}")
