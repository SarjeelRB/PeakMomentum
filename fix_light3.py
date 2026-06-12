content = open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', encoding='utf-8').read()

# JS patch: override navigate() to use inline styles for nav state
# AND extend applyTheme() to fix shield rows in light theme
PATCH = """<script>
// ===== PATCH: Nav active state via inline styles (bypasses CSS specificity) =====
(function() {
  const _nav = window.navigate;
  window.navigate = function(id) {
    _nav(id);
    // Force inline styles on nav buttons to override any Tailwind classes
    document.querySelectorAll('button.nav-a').forEach(function(b) {
      const isActive = b.getAttribute('data-screen') === id;
      if (isActive) {
        b.style.backgroundColor = '#262626';
        b.style.color = '#ff906a';
      } else {
        b.style.backgroundColor = 'transparent';
        b.style.color = '#adaaaa';
      }
      // Light theme overrides
      const theme = document.documentElement.getAttribute('data-theme');
      if (theme === 'light') {
        if (isActive) {
          b.style.backgroundColor = 'rgba(201,79,32,0.18)';
          b.style.color = '#c94f20';
        } else {
          b.style.backgroundColor = 'transparent';
          b.style.color = '#888888';
        }
      }
    });
  };

  // ===== PATCH: applyTheme() — fix shield rows + nav in light theme =====
  const _theme = window.applyTheme;
  window.applyTheme = function(theme, swId) {
    _theme(theme, swId);

    // Fix shield app rows
    document.querySelectorAll('.shield-app-row').forEach(function(row) {
      if (theme === 'light') {
        row.style.backgroundColor = '#e0dede';
        row.querySelectorAll('.font-bold').forEach(function(el) { el.style.color = '#1a1a1a'; });
        row.querySelectorAll('div').forEach(function(el) {
          if (el.classList.contains('text-on-surface-variant') || el.style.fontSize === '11px' || el.className.includes('11px')) {
            el.style.color = '#6b6868';
          }
        });
      } else {
        row.style.backgroundColor = '';
        row.querySelectorAll('.font-bold').forEach(function(el) { el.style.color = ''; });
        row.querySelectorAll('div').forEach(function(el) { el.style.color = ''; });
      }
    });

    // Re-apply nav styles after theme change
    const activeScreen = document.querySelector('.screen.active');
    if (activeScreen) {
      const currentId = activeScreen.id.replace('s-', '');
      document.querySelectorAll('button.nav-a').forEach(function(b) {
        const isActive = b.getAttribute('data-screen') === currentId;
        if (theme === 'light') {
          if (isActive) {
            b.style.backgroundColor = 'rgba(201,79,32,0.18)';
            b.style.color = '#c94f20';
          } else {
            b.style.backgroundColor = 'transparent';
            b.style.color = '#888888';
          }
        } else {
          if (isActive) {
            b.style.backgroundColor = '#262626';
            b.style.color = '#ff906a';
          } else {
            b.style.backgroundColor = 'transparent';
            b.style.color = '#adaaaa';
          }
        }
      });
    }
  };

  // Run once on load to fix initial state
  window.addEventListener('DOMContentLoaded', function() {
    const savedTheme = localStorage.getItem('pm-theme') || 'dark';
    if (savedTheme === 'light') {
      setTimeout(function() {
        document.querySelectorAll('.shield-app-row').forEach(function(row) {
          row.style.backgroundColor = '#e0dede';
          row.querySelectorAll('.font-bold').forEach(function(el) { el.style.color = '#1a1a1a'; });
        });
        // Fix initial nav (habits is default active)
        document.querySelectorAll('button.nav-a').forEach(function(b) {
          const isActive = b.classList.contains('active');
          b.style.backgroundColor = isActive ? 'rgba(201,79,32,0.18)' : 'transparent';
          b.style.color = isActive ? '#c94f20' : '#888888';
        });
      }, 100);
    }
  });
})();
</script>"""

# Inject before </body>
content = content.replace('</body></html>', PATCH + '\n</body></html>')
open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', 'w', encoding='utf-8').write(content)
print(f"Done! JS patch applied. File: {len(content)} bytes")
