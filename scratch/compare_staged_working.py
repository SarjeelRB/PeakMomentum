import subprocess

def run():
    # Get the index (staged) version of app.html
    staged_content = subprocess.check_output(['git', 'show', ':app.html']).decode('utf-8', errors='ignore')
    
    with open('app.html', 'r', encoding='utf-8', errors='ignore') as f:
        working_content = f.read()

    print("Staged version length:", len(staged_content))
    print("Working version length:", len(working_content))
    
    staged_lines = staged_content.splitlines()
    working_lines = working_content.splitlines()
    print("Staged lines count:", len(staged_lines))
    print("Working lines count:", len(working_lines))
    
    # Print first 30 lines of staged vs working
    print("\n--- FIRST 30 LINES OF STAGED ---")
    for i, line in enumerate(staged_lines[:30]):
        print(f"{i+1}: {line}")
        
    print("\n--- FIRST 30 LINES OF WORKING ---")
    for i, line in enumerate(working_lines[:30]):
        print(f"{i+1}: {line}")

if __name__ == '__main__':
    run()
