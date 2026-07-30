Created At: 2026-06-24T03:11:42Z
Completed At: 2026-06-24T03:11:42Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/css/styles.css`
Total Lines: 3283
Total Bytes: 77027
Showing lines 55 to 105
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
55: /* SCREENS */
56: .screen{display:none;position:absolute;top:72px;left:0;right:0;bottom:72px;overflow-y:auto;-webkit-overflow-scrolling:touch;padding:20px 20px 20px}
57: .screen.active{display:block}
58: 
59: /* ===== DESKTOP LAYOUT (>=900px) ===== */
60: @media(min-width:900px){
61:   body:not(.preview-mobile-mode){overflow:hidden;}
62:   body:not(.preview-mobile-mode) #sidebar{display:flex;}
63:   body:not(.preview-mobile-mode) #mobile-nav{display:none !important;}
64:   body:not(.preview-mobile-mode) header{left:240px !important;}
65:   body:not(.preview-mobile-mode) .screen{
66:     top:72px !important;
67:     bottom:0 !important;
68:     padding:32px 40px 40px !important;
69:   }
70:   /* Content max-width centering inside screens */
71:   body:not(.preview-mobile-mode) .screen-inner{
72:     max-width:880px;
73:     margin:0 auto;
74:   }
75:   /* Habits screen: side-by-side layout */
76:   body:not(.preview-mobile-mode) #habits-desktop-grid{
77:     display:grid;
78:     grid-template-columns:1fr 340px;
79:     gap:24px;
80:     align-items:start;
81:   }
82:   body:not(.preview-mobile-mode) #habits-sidebar-panel{
83:     display:flex;
84:     flex-direction:column;
85:     gap:14px;
86:   }
87:   /* Hide mobile-only elements on desktop */
88:   body:not(.preview-mobile-mode) .mobile-only{display:none !important;}
89:   /* Show desktop-only elements */
90:   body:not(.preview-mobile-mode) .desktop-only{display:flex !important;}
91: }
92: @media(max-width:899px){
93:   #habits-desktop-grid{display:block;}
94:   #habits-sidebar-panel{display:none;}
95:   .desktop-only{display:none !important;}
96: }
97: body.preview-mobile-mode #habits-desktop-grid{display:block;}
98: body.preview-mobile-mode #habits-sidebar-panel{display:none;}
99: body.preview-mobile-mode .desktop-only{display:none !important;}
100: body.preview-mobile-mode .mobile-only{display:flex !important;}
101: .blade{height:8px;border-radius:99px;background:#262626;overflow:hidden}
102: .bf{height:100%;border-radius:99px;background:linear-gradient(90deg,#ff906a,#fc7d75);box-shadow:0 0 10px rgba(255,144,106,.35)}
103: .card{background:#1a1a1a;border-radius:24px;padding:20px;margin-bottom:14px}
104: .chip{background:#262626;border-radius:10px;padding:6px 16px;font-size:12px;font-weight:700;cursor:pointer;border:none;color:#adaaaa;transition:all .2s}
105: .chip.on{background:#ff906a;color:#591700}
The above content does NOT show the entire file contents. If you need to view any lines of the file which were not shown to complete your task, call this tool again to view those lines.
