from html.parser import HTMLParser

class TraceChecker(HTMLParser):
    def __init__(self):
        super().__init__()
        self.stack = []

    def handle_starttag(self, tag, attrs):
        if tag == 'div':
            id_val = dict(attrs).get('id', '')
            class_val = dict(attrs).get('class', '')
            self.stack.append((self.getpos()[0], id_val, class_val))
            if id_val and id_val.startswith('s-'):
                print(f"OPENED SCREEN: {id_val} at line {self.getpos()[0]}")

    def handle_endtag(self, tag):
        if tag == 'div':
            if not self.stack:
                print(f"Extra </div> at line {self.getpos()[0]}")
            else:
                line, id_val, class_val = self.stack.pop()
                if id_val and id_val.startswith('s-'):
                    print(f"CLOSED SCREEN: {id_val} (opened at line {line}) at line {self.getpos()[0]}")
                elif id_val in ['app-shell', 'main-content']:
                    print(f"CLOSED MAIN CONTAINER: {id_val} (opened at line {line}) at line {self.getpos()[0]}")

with open('app.html', 'r', encoding='utf-8') as f:
    content = f.read()

checker = TraceChecker()
checker.feed(content)
