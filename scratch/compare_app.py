import os

orig_path = "scratch/original_app.html"
if os.path.exists(orig_path):
    size = os.path.getsize(orig_path)
    # try utf-16
    try:
        with open(orig_path, 'r', encoding='utf-16') as f:
            lines = len(f.readlines())
        print(f"Original app.html (utf-16): size={size} bytes, lines={lines}")
    except Exception as e:
        print("utf-16 failed:", e)
else:
    print("Original app.html not found")
