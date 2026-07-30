import subprocess

# Run git show HEAD:app.html and output to a clean utf-8 file
try:
    result = subprocess.run(["git", "show", "HEAD:app.html"], capture_output=True, check=True)
    with open("scratch/clean_original_app.html", "wb") as f:
        f.write(result.stdout)
    print("Successfully wrote scratch/clean_original_app.html")
except Exception as e:
    print("Failed:", e)
