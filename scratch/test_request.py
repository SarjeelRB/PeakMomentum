import urllib.request

try:
    with urllib.request.urlopen('http://localhost:8080/app.html', timeout=3) as response:
        html = response.read().decode('utf-8', errors='ignore')
        print("Status code:", response.status)
        print("Response length:", len(html))
        print("First 200 chars:")
        print(html[:200])
except Exception as e:
    print("Error connecting to server:", e)
