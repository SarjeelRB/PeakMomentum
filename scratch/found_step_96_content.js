Created At: 2026-06-24T03:11:33Z
Completed At: 2026-06-24T03:11:33Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/js/app.js`
Total Lines: 4530
Total Bytes: 182139
Showing lines 1 to 100
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
1: // ============================================================
2: // VIEW MODE SWITCHER & SIMULATOR CONTROL
3: // ============================================================
4: function setAppView(view) {
5:   var body = document.body;
6:   var toggleMobile = document.getElementById('toggle-view-mobile');
7:   var toggleDesktop = document.getElementById('toggle-view-desktop');
8:   var dashboard = document.getElementById('simulator-dashboard');
9: 
10:   if (view === 'mobile') {
11:     body.classList.remove('preview-desktop-mode');
12:     body.classList.add('preview-mobile-mode');
13:     if (toggleMobile) toggleMobile.classList.add('active');
14:     if (toggleDesktop) toggleDesktop.classList.remove('active');
15:     if (dashboard) dashboard.style.display = 'flex';
16:   } else {
17:     body.classList.remove('preview-mobile-mode');
18:     body.classList.add('preview-desktop-mode');
19:     if (toggleMobile) toggleMobile.classList.remove('active');
20:     if (toggleDesktop) toggleDesktop.classList.add('active');
21:     if (dashboard) dashboard.style.display = 'none';
22:   }
23:   localStorage.setItem('pm-view-preference', view);
24:   
25:   // Trigger resize event to force canvas/charts to recalculate width
26:   setTimeout(function() {
27:     window.dispatchEvent(new Event('resize'));
28:   }, 80);
29: }
30: 
31: window.copyConnectLink = function() {
32:   var url = document.getElementById('connect-url-display').textContent;
33:   navigator.clipboard.writeText(url).then(function() {
34:     var btn = document.querySelector('.connect-
<truncated 720 bytes>
);
54:   if (qrEl) {
55:     qrEl.innerHTML = '';
56:     new QRCode(qrEl, {
57:       text: connectUrl,
58:       width: 140,
59:       height: 140,
60:       colorDark: '#000000',
61:       colorLight: '#ffffff',
62:       correctLevel: QRCode.CorrectLevel.M
63:     });
64:   }
65:   var displayEl = document.getElementById('connect-url-display');
66:   if (displayEl) {
67:     displayEl.textContent = connectUrl;
68:   }
69: 
70:   // Set active states based on preference
71:   var savedView = localStorage.getItem('pm-view-preference') || 'mobile';
72:   setAppView(savedView);
73: }
74: 
75: initSimulator();
76: 
77: // ============================================================
78: // NAVIGATION
79: // ============================================================
80: function navigate(id) {
81:   document.querySelectorAll('.screen').forEach(s => s.classList.remove('active'));
82:   var el = document.getElementById('s-'+id);
83:   if (el) el.classList.add('active');
84:   // Sync bottom nav
85:   document.querySelectorAll('.nav-a').forEach(b => b.classList.toggle('active', b.getAttribute('data-screen') === id));
86:   // Sync sidebar
87:   document.querySelectorAll('.sidebar-btn').forEach(b => b.classList.toggle('active', b.getAttribute('data-screen') === id));
88:   var nav = document.querySelector('nav');
89:   if (nav) nav.classList.remove('nav-off');
90:   if (id === 'habits') renderHabits();
91:   if (id === 'focus') renderFocusStats();
92:   if (id === 'performance') renderProgress();
93:   if (id === 'journal') renderJournal();
94:   if (id === 'coach') COACH.init();
95:   if (id === 'tracking') TRACK.render();
96:   if (id === 'breathing') renderBreathingQuote();
97:   if (id === 'achievements') renderAchievements();
98:   if (id === 'settings') renderProfile();
99: }
100: 
The above content does NOT show the entire file contents. If you need to view any lines of the file which were not shown to complete your task, call this tool again to view those lines.
