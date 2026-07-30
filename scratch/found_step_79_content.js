Created At: 2026-06-23T16:09:41Z
Completed At: 2026-06-23T16:09:41Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/app.html`
Total Lines: 899
Total Bytes: 41796
Showing lines 175 to 205
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
175: <!-- TRACKING SCREEN -->
176: <div id="s-tracking" class="screen"></div>
177: 
178: <!-- NAV (mobile only) -->
179: <nav id="mobile-nav" class="fixed bottom-0 left-0 w-full z-50 flex justify-around items-center px-4 pb-6 pt-3 bg-[#1a1a1a]/90 backdrop-blur-2xl rounded-t-[28px] shadow-[0_-10px_40px_rgba(0,0,0,0.5)]">
180:   <button class="nav-a flex flex-col items-center justify-center gap-1 px-3 py-2 rounded-xl cursor-pointer text-[9px] font-bold tracking-widest uppercase transition-all duration-200 active" data-screen="habits" onclick="navigate('habits')"><span class="material-symbols-outlined text-[22px]">event_repeat</span>Habits</button>
181:   <button class="nav-a flex flex-col items-center justify-center gap-1 px-3 py-2 rounded-xl cursor-pointer text-[9px] font-bold tracking-widest uppercase transition-all duration-200" data-screen="performance" onclick="navigate('performance')"><span class="material-symbols-outlined text-[22px]">insights</span>Progress</button>
182:   <button class="nav-a flex flex-col items-center justify-center gap-1 px-3 py-2 rounded-xl cursor-pointer text-[9px] font-bold tracking-widest uppercase transition-all duration-200" data-screen="focus" onclick="navigate('focus')"><span class="material-symbols-outlined text-[22px]">timer</span>Focus</button>
183:   <button class="nav-a flex flex-col items-center justify-center gap-1 px-3 py-2 rounded-xl cursor-pointer text-[9px] font-bold tracking-widest uppercase transition-all duration-200" data-screen="coach" onclick="navigate('coach')">
184:     <span class="material-symbols-outlined text-[22px]">psychology</span>Coach
185:   </button>
186:   <button class="nav-a flex flex-col items-center justify-center gap-1 px-3 py-2 rounded-xl cursor-pointer text-[9px] font-bold tracking-widest uppercase transition-all duration-200" data-screen="settings" onclick="navigate('settings')"><span class="material-symbols-outlined text-[22px]">settings</span>More</button>
187: </nav>
188: </div><!-- /relative wrapper -->
189: </div><!-- /main-content -->
190: </div><!-- /app-shell -->
191: 
192: <!-- ===== DAILY CHECK-IN OVERLAY ===== -->
193: <div class="checkin-overlay" id="checkin-overlay">
194: 
195:   <!-- Progress bar -->
196:   <div class="checkin-progress-bar">
197:     <div class="checkin-progress-fill" id="ci-progress" style="width:0%"></div>
198:   </div>
199: 
200:   <!-- Steps -->
201:   <div class="checkin-body">
202: 
203:     <!-- Step 1: Good morning -->
204:     <div class="checkin-step active" id="ci-step-0">
205:       <div class="checkin-emoji" id="ci-greeting-emoji">🌅</div>
The above content does NOT show the entire file contents. If you need to view any lines of the file which were not shown to complete your task, call this tool again to view those lines.
