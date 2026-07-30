with open("scratch/clean_original_app.html", "r", encoding="utf-8") as f:
    lines = f.readlines()

head_part = "".join(lines[0:19])
# Add stylesheet link and close head
head_part += '<link rel="stylesheet" href="css/styles.css"/>\n</head>\n'

# Body part: lines 3212 to 4643 (which is index 3211 to 3643 in 0-based indexing? Wait!)
# Wait, let's verify line numbers:
# Line 3212 is index 3211.
# Line 4643 is index 4642.
body_part = "".join(lines[3211:4643])

# Page loader script
loader_script = """
<!-- ===== PAGE LOADER — fetches pages/*.html into screen divs ===== -->
<script>
(function() {
  var pages = [
    'habits', 'performance', 'focus', 'coach',
    'journal', 'breathing', 'add', 'achievements',
    'settings', 'tracking'
  ];

  var promises = pages.map(function(name) {
    return fetch('pages/' + name + '.html')
      .then(function(r) { return r.text(); })
      .then(function(html) {
        var el = document.getElementById('s-' + name);
        if (el) el.innerHTML = html;
      })
      .catch(function(e) {
        console.warn('Could not load page: ' + name, e);
      });
  });

  Promise.all(promises).then(function() {
    // All pages loaded — now bootstrap the app
    var s = document.createElement('script');
    s.src = 'js/app.js';
    document.body.appendChild(s);
  });
})();
</script>
"""

footer_part = "\n</body>\n</html>\n"

full_app_html = head_part + body_part + loader_script + footer_part

with open("app.html", "w", encoding="utf-8") as f:
    f.write(full_app_html)

print("Successfully reconstructed app.html!")
