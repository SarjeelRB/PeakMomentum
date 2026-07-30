Created At: 2026-06-24T03:11:52Z
Completed At: 2026-06-24T03:11:52Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/css/styles.css`
Total Lines: 3279
Total Bytes: 76465
Showing lines 2950 to 3279
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
2950: .coach-send-btn:hover { transform: scale(1.06); }
2951: .coach-send-btn:active { transform: scale(0.95); }
2952: .coach-send-btn:disabled { opacity: 0.4; cursor: not-allowed; }
2953: .coach-send-btn .material-symbols-outlined {
2954:   color: var(--primary-dark);
2955:   font-size: 20px;
2956: }
2957: .coach-weekly-card {
2958:   background: linear-gradient(135deg, rgba(255,144,106,0.08), rgba(245,178,255,0.05));
2959:   border: 1px solid rgba(255,144,106,0.2);
2960:   border-radius: 20px;
2961:   padding: 18px;
2962:   margin-bottom: 20px;
2963: }
2964: .coach-weekly-grid {
2965:   display: grid;
2966:   grid-template-columns: repeat(3, 1fr);
2967:   gap: 10px;
2968:   margin-top: 14px;
2969: }
2970: .coach-weekly-stat {
2971:   text-align: center;
2972:   background: rgba(0,0,0,0.15);
2973:   border-radius: 14px;
2974:   padding: 12px 8px;
2975: }
2976: .coach-weekly-val {
2977:   font-family: Epilogue, sans-serif;
2978:   font-size: 22px;
2979:   font-weight: 900;
2980:   color: var(--primary);
2981:   line-height: 1;
2982:   margin-bottom: 3px;
2983: }
2984: .coach-weekly-lbl {
2985:   font-size: 9px;
2986:   font-weight: 800;
2987:   color: var(--text-sub);
2988:   text-transform: uppercase;
2989:   letter-spacing: 0.08em;
2990: }
2991: 
2992: /* ===== DESKTOP PREVIEW AND SIMULATOR STYLES ===== */
2993: @media(min-width: 1024px) {
2994:   /* Under simulator mode, layout becomes flex side-by-side */
2995:   body.preview-mobile-mode {
2996:     display: flex !important;
2997:     align-items: center !important;
2998: 
<truncated 7634 bytes>
y);
3215:   color: var(--primary-dark);
3216:   box-shadow: 0 4px 12px rgba(255, 144, 106, 0.25);
3217: }
3218: 
3219: /* Connection panel card styling */
3220: .connect-card {
3221:   background: rgba(255, 255, 255, 0.02);
3222:   border: 1px solid var(--border);
3223:   border-radius: 20px;
3224:   padding: 20px;
3225:   text-align: center;
3226: }
3227: .connect-badge {
3228:   display: inline-flex;
3229:   align-items: center;
3230:   gap: 6px;
3231:   background: rgba(255, 144, 106, 0.12);
3232:   color: var(--primary);
3233:   border-radius: 8px;
3234:   padding: 4px 12px;
3235:   font-size: 9px;
3236:   font-weight: 800;
3237:   letter-spacing: 0.06em;
3238:   text-transform: uppercase;
3239:   margin-bottom: 12px;
3240: }
3241: .connect-qr-wrapper {
3242:   background: #fff;
3243:   border-radius: 16px;
3244:   padding: 12px;
3245:   display: inline-block;
3246:   margin-bottom: 12px;
3247:   box-shadow: 0 8px 30px rgba(0,0,0,0.3);
3248: }
3249: .connect-qr-wrapper canvas {
3250:   display: block;
3251: }
3252: .connect-url {
3253:   font-size: 11px;
3254:   color: var(--primary);
3255:   background: var(--bg-variant);
3256:   border: 1px solid rgba(255, 144, 106, 0.15);
3257:   border-radius: 10px;
3258:   padding: 8px 12px;
3259:   word-break: break-all;
3260:   font-weight: 700;
3261:   margin-bottom: 12px;
3262:   text-align: left;
3263: }
3264: .connect-copy-btn {
3265:   width: 100%;
3266:   padding: 10px;
3267:   background: rgba(255, 255, 255, 0.08);
3268:   border: 1px solid var(--border);
3269:   border-radius: 12px;
3270:   color: var(--text);
3271:   font-size: 11px;
3272:   font-weight: 700;
3273:   cursor: pointer;
3274:   transition: all 0.2s;
3275: }
3276: .connect-copy-btn:hover {
3277:   background: rgba(255, 255, 255, 0.14);
3278: }
3279: 
The above content does NOT show the entire file contents. If you need to view any lines of the file which were not shown to complete your task, call this tool again to view those lines.
