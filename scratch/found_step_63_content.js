Created At: 2026-06-23T16:08:35Z
Completed At: 2026-06-23T16:08:35Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/css/styles.css`
Total Lines: 2991
Total Bytes: 68407
Showing lines 58 to 100
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
58: 
59: /* ===== DESKTOP LAYOUT (>=900px) ===== */
60: @media(min-width:900px){
61:   body{overflow:hidden;}
62:   #sidebar{display:flex;}
63:   #mobile-nav{display:none !important;}
64:   header{left:240px !important;}
65:   .screen{
66:     top:72px !important;
67:     bottom:0 !important;
68:     padding:32px 40px 40px !important;
69:   }
70:   /* Content max-width centering inside screens */
71:   .screen-inner{
72:     max-width:880px;
73:     margin:0 auto;
74:   }
75:   /* Habits screen: side-by-side layout */
76:   #habits-desktop-grid{
77:     display:grid;
78:     grid-template-columns:1fr 340px;
79:     gap:24px;
80:     align-items:start;
81:   }
82:   #habits-sidebar-panel{
83:     display:flex;
84:     flex-direction:column;
85:     gap:14px;
86:   }
87:   /* Hide mobile-only elements on desktop */
88:   .mobile-only{display:none !important;}
89:   /* Show desktop-only elements */
90:   .desktop-only{display:flex !important;}
91: }
92: @media(max-width:899px){
93:   #habits-desktop-grid{display:block;}
94:   #habits-sidebar-panel{display:none;}
95:   .desktop-only{display:none !important;}
96: }
97: .blade{height:8px;border-radius:99px;background:#262626;overflow:hidden}
98: .bf{height:100%;border-radius:99px;background:linear-gradient(90deg,#ff906a,#fc7d75);box-shadow:0 0 10px rgba(255,144,106,.35)}
99: .card{background:#1a1a1a;border-radius:24px;padding:20px;margin-bottom:14px}
100: .chip{background:#262626;border-radius:10px;padding:6px 16px;font-size:12px;font-weight:700;cursor:pointer;border:none;color:#adaaaa;transition:all .2s}
The above content does NOT show the entire file contents. If you need to view any lines of the file which were not shown to complete your task, call this tool again to view those lines.
