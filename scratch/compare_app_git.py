import subprocess

def run():
    # Run git show HEAD:app.html to get the HEAD version of app.html
    head_content = subprocess.check_output(['git', 'show', 'HEAD:app.html']).decode('utf-8', errors='ignore')
    
    with open('app.html', 'r', encoding='utf-8', errors='ignore') as f:
        working_content = f.read()

    print("HEAD version length:", len(head_content))
    print("Working version length:", len(working_content))
    
    # Compare line numbers
    head_lines = head_content.splitlines()
    working_lines = working_content.splitlines()
    print("HEAD lines count:", len(head_lines))
    print("Working lines count:", len(working_lines))
    
    # Let's print the first 20 lines of each
    print("\n--- FIRST 20 LINES OF HEAD ---")
    for i, line in enumerate(head_lines[:20]):
        print(f"{i+1}: {line}")
        
    print("\n--- FIRST 20 LINES OF WORKING ---")
    for i, line in enumerate(working_lines[:20]):
        print(f"{i+1}: {line}")

if __name__ == '__main__':
    run()
