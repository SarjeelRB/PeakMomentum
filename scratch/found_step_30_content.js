Created At: 2026-06-23T16:05:54Z
Completed At: 2026-06-23T16:05:55Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/js/app.js`
Total Lines: 4454
Total Bytes: 179460
Showing lines 1 to 800
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
1: // ============================================================
2: // NAVIGATION
3: // ============================================================
4: function navigate(id) {
5:   document.querySelectorAll('.screen').forEach(s => s.classList.remove('active'));
6:   var el = document.getElementById('s-'+id);
7:   if (el) el.classList.add('active');
8:   // Sync bottom nav
9:   document.querySelectorAll('.nav-a').forEach(b => b.classList.toggle('active', b.getAttribute('data-screen') === id));
10:   // Sync sidebar
11:   document.querySelectorAll('.sidebar-btn').forEach(b => b.classList.toggle('active', b.getAttribute('data-screen') === id));
12:   var nav = document.querySelector('nav');
13:   if (nav) nav.classList.remove('nav-off');
14:   if (id === 'habits') renderHabits();
15:   if (id === 'focus') renderFocusStats();
16:   if (id === 'performance') renderProgress();
17:   if (id === 'journal') renderJournal();
18:   if (id === 'coach') COACH.init();
19:   if (id === 'tracking') TRACK.render();
20:   if (id === 'breathing') renderBreathingQuote();
21:   if (id === 'achievements') renderAchievements();
22:   if (id === 'settings') renderProfile();
23: }
24: 
25: // Performance tabs
26: function switchTab(t) {
27:   document.getElementById('v-hm').style.display = t==='hm'?'block':'none';
28:   document.getElementById('v-st').style.display = t==='st'?'block':'none';
29:   document.getElementById('tab-hm').className = 'px-6 py-2 rounded-lg font-bold text-sm tracking-wide transition-all '+(t==='hm'?'bg-surface-container-highest text-primary':'text-on-su
<truncated 30771 bytes>
7:   if(!overlay)return;
748:   var userLabel=document.getElementById('block-user-label');
749:   var copy=document.getElementById('block-limit-copy');
750:   if(userLabel)userLabel.textContent=user.name+' has hit the limit.';
751:   if(copy)copy.textContent='Screen Time: '+user.used+'m / '+user.limit+'m. Take control. Earn your time.';
752:   overlay.style.display='flex';
753: }
754: 
755: function hideBlockScreen(){
756:   var overlay=document.getElementById('block-screen');
757:   if(overlay)overlay.style.display='none';
758: }
759: 
760: function scheduleBlockRecheck(delay){
761:   if(trackingUnlockTimer)clearTimeout(trackingUnlockTimer);
762:   trackingUnlockTimer=setTimeout(function(){
763:     localStorage.removeItem('pm-tracking-unlock-until');
764:     checkLimit();
765:   },Math.max(0,delay));
766: }
767: 
768: function completeTask(){
769:   var tenMinutes=10*60*1000;
770:   localStorage.setItem('pm-tracking-unlock-until',String(Date.now()+tenMinutes));
771:   alert('Task completed! 10 min unlocked');
772:   hideBlockScreen();
773:   scheduleBlockRecheck(tenMinutes);
774: }
775: 
776: function closeApp(){
777:   hideBlockScreen();
778: }
779: 
780: function dailyReset() {
781:   var today = new Date().toDateString();
782:   if (PM.lastReset === today) return;
783: 
784:   var habits = PM.habits;
785:   var yesterday = PM.lastReset;
786:   if (yesterday) {
787:     var done = habits.filter(function(h){ return h.done; }).length;
788:     var total = habits.length;
789:     var hist = PM.history;
790:     hist[yesterday] = {
791:       done: done,
792:       total: total,
793:       pct: total ? Math.round((done / total) * 100) : 0
794:     };
795:     PM.history = hist;
796:   }
797: 
798:   habits.forEach(function(h){
799:     h.done = false;
800:     h.progress = 0;
The above content does NOT show the entire file contents. If you need to view any lines of the file which were not shown to complete your task, call this tool again to view those lines.
