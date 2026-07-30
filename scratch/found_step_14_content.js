Created At: 2026-06-23T16:04:54Z
Completed At: 2026-06-23T16:04:55Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/css/styles.css`
Total Lines: 2991
Total Bytes: 68407
Showing lines 1 to 800
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
1: 
2: .material-symbols-outlined{font-variation-settings:'FILL' 0,'wght' 400,'GRAD' 0,'opsz' 24}
3: body{font-family:Manrope,sans-serif;background:#0e0e0e;color:#fff;overflow:hidden;height:100dvh}
4: .hf{font-family:Epilogue,sans-serif}
5: 
6: /* ===== APP SHELL ===== */
7: #app-shell{display:flex;height:100dvh;overflow:hidden}
8: 
9: /* SIDEBAR - desktop only */
10: #sidebar{
11:   display:none;
12:   width:240px;
13:   flex-shrink:0;
14:   background:#111111;
15:   border-right:1px solid #262626;
16:   flex-direction:column;
17:   padding:24px 12px;
18:   gap:4px;
19:   position:relative;
20:   z-index:60;
21: }
22: #sidebar .logo{
23:   display:flex;align-items:center;gap:8px;
24:   padding:8px 12px 24px;
25: }
26: .sidebar-btn{
27:   display:flex;align-items:center;gap:12px;
28:   padding:11px 14px;
29:   border-radius:14px;
30:   border:none;
31:   background:transparent;
32:   color:#adaaaa;
33:   font-family:Manrope,sans-serif;
34:   font-size:13px;
35:   font-weight:700;
36:   cursor:pointer;
37:   transition:all .2s;
38:   width:100%;
39:   text-align:left;
40: }
41: .sidebar-btn:hover{background:#1a1a1a;color:#fff;}
42: .sidebar-btn.active{background:rgba(255,144,106,0.14);color:#ff906a;}
43: .sidebar-btn .material-symbols-outlined{font-size:20px;flex-shrink:0;}
44: #sidebar .spacer{flex:1;}
45: 
46: /* MAIN CONTENT AREA */
47: #main-content{
48:   flex:1;
49:   overflow:hidden;
50:   position:relative;
51:   display:flex;
52:   flex-direction:column;
53: }
54: 
55: /* SCREENS */
56: .screen{display:none;position
<truncated 22509 bytes>

728:   border-bottom: 1px solid var(--border);
729: }
730: .freeze-history-row:last-child {
731:   border-bottom: none;
732: }
733: .freeze-earned-tag {
734:   display: inline-flex;
735:   align-items: center;
736:   gap: 4px;
737:   background: rgba(99,179,237,0.12);
738:   color: #63b3ed;
739:   border-radius: 8px;
740:   padding: 3px 10px;
741:   font-size: 10px;
742:   font-weight: 800;
743:   letter-spacing: 0.06em;
744: }
745: .freeze-used-tag {
746:   display: inline-flex;
747:   align-items: center;
748:   gap: 4px;
749:   background: rgba(255,113,108,0.12);
750:   color: #ff716c;
751:   border-radius: 8px;
752:   padding: 3px 10px;
753:   font-size: 10px;
754:   font-weight: 800;
755:   letter-spacing: 0.06em;
756: }
757: 
758: /* ===== MOMENTUM SCORE ===== */
759: .mscore-ring-wrap {
760:   position: relative;
761:   width: 180px;
762:   height: 180px;
763:   margin: 0 auto;
764: }
765: .mscore-ring-wrap canvas {
766:   position: absolute;
767:   top: 0; left: 0;
768: }
769: .mscore-ring-inner {
770:   position: absolute;
771:   inset: 0;
772:   display: flex;
773:   flex-direction: column;
774:   align-items: center;
775:   justify-content: center;
776:   pointer-events: none;
777: }
778: .mscore-number {
779:   font-family: Epilogue, sans-serif;
780:   font-size: 52px;
781:   font-weight: 900;
782:   line-height: 1;
783:   color: var(--primary);
784: }
785: .mscore-label {
786:   font-size: 10px;
787:   font-weight: 800;
788:   text-transform: uppercase;
789:   letter-spacing: 0.15em;
790:   color: var(--text-sub);
791:   margin-top: 4px;
792: }
793: .mscore-tier-badge {
794:   display: inline-flex;
795:   align-items: center;
796:   gap: 6px;
797:   padding: 5px 14px;
798:   border-radius: 20px;
799:   font-size: 11px;
800:   font-weight: 900;
The above content does NOT show the entire file contents. If you need to view any lines of the file which were not shown to complete your task, call this tool again to view those lines.
