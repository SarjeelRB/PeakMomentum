Created At: 2026-06-23T16:08:27Z
Completed At: 2026-06-23T16:08:27Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/css/styles.css`
Total Lines: 2991
Total Bytes: 68407
Showing lines 2900 to 2991
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
2900:   font-weight: 700;
2901:   color: var(--text);
2902:   cursor: pointer;
2903:   transition: all 0.18s;
2904:   white-space: nowrap;
2905: }
2906: .coach-prompt-chip:hover {
2907:   border-color: var(--primary);
2908:   color: var(--primary);
2909:   background: rgba(255,144,106,0.08);
2910: }
2911: .coach-input-row {
2912:   display: flex;
2913:   gap: 10px;
2914:   align-items: flex-end;
2915: }
2916: .coach-input {
2917:   flex: 1;
2918:   background: var(--bg-variant);
2919:   border: 1.5px solid var(--border);
2920:   border-radius: 18px;
2921:   padding: 12px 16px;
2922:   font-family: Manrope, sans-serif;
2923:   font-size: 13px;
2924:   font-weight: 600;
2925:   color: var(--text);
2926:   outline: none;
2927:   resize: none;
2928:   line-height: 1.5;
2929:   min-height: 46px;
2930:   max-height: 120px;
2931:   transition: border-color 0.2s;
2932: }
2933: .coach-input:focus {
2934:   border-color: rgba(255,144,106,0.5);
2935: }
2936: .coach-input::placeholder { color: var(--text-sub); }
2937: .coach-send-btn {
2938:   width: 44px;
2939:   height: 44px;
2940:   border-radius: 14px;
2941:   background: var(--primary);
2942:   border: none;
2943:   cursor: pointer;
2944:   display: flex;
2945:   align-items: center;
2946:   justify-content: center;
2947:   flex-shrink: 0;
2948:   transition: transform 0.15s, opacity 0.2s;
2949: }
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
The above content does NOT show the entire file contents. If you need to view any lines of the file which were not shown to complete your task, call this tool again to view those lines.
