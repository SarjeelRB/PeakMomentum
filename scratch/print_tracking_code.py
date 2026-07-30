with open("scratch/tracking_details.txt", "r", encoding="utf-8") as f:
    content = f.read()

# Let's search for "INDEX: 2" or "STEP INDEX: 49" or similar
# Let's find "STEP INDEX: 49" in content
pos = content.find("STEP INDEX: 49")
if pos != -1:
    print(content[pos:pos+4000])
else:
    print("STEP INDEX: 49 not found in tracking_details.txt")
