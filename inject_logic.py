content = open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', encoding='utf-8').read()

LOGIC_JS = r"""
<script>
// ============================================================
// PEAKMOMENTUM — WORKING LOGIC LAYER
// ============================================================

// ---- DATA STORE ----
const PM = {
  get habits() { return JSON.parse(localStorage.getItem('pm-habits') || 'null') || PM.defaultHabits(); },
  set habits(v) { localStorage.setItem('pm-habits', JSON.stringify(v)); },
  get settings() { return JSON.parse(localStorage.getItem('pm-settings') || '{}'); },
  set settings(v) { localStorage.setItem('pm-settings', JSON.stringify(v)); },
  defaultHabits() {
    return [
      { id:1, name:'Deep Work Session', category:'Productivity', emoji:'🔥', goal:'60 mins focus', unit:'MIN', target:60, done:false, progress:45, color:'text-primary' },
      { id:2, name:'Hydrate Well', category:'Wellness', emoji:'💧', goal:'2.5 Liters', unit:'L', target:2.5, done:false, progress:1.0, color:'text-tertiary' },
      { id:3, name:'Evening Reading', category:'Mindset', emoji:'📖', goal:'20 Pages', unit:'PGS', target:20, done:false, progress:0, color:'text-secondary' },
      { id:4, name:'Morning Run', category:'Fitness', emoji:'🏃', goal:'5 km', unit:'KM', target:5, done:true, progress:5, color:'text-primary' },
      { id:5, name:'Meditation', category:'Mindfulness', emoji:'🧘', goal:'10 mins', unit:'MIN', target:10, done:false, progress:0, color:'text-tertiary' },
    ];
  }
};

// ---- HABIT RENDERING ----
function renderHabits() {
  const habits = PM.habits;
  const container = document.getElementById('habit-list');
  if (!container) return;
  container.innerHTML = '';

  const done = habits.filter(h => h.done).length;
  const total = habits.length;
  const remaining = total - done;

  // Update hero stats
  const el = document.getElementById('habits-remaining');
  if (el) el.textContent = remaining + ' habit' + (remaining !== 1 ? 's' : '') + ' remaining';
  const doneEl = document.getElementById('stat-done');
  if (doneEl) doneEl.textContent = done + '/' + total;

  habits.forEach(h => {
    const pct = Math.min(100, Math.round((h.progress / h.target) * 100));
    const isDone = h.done;
    const icon = isDone ? 'check' : (h.progress > 0 ? 'add' : 'play_arrow');
    const btnBg = isDone ? 'bg-primary' : 'bg-surface-variant';
    const btnIconCls = isDone ? 'text-on-primary' : 'text-primary';
    const dots = Array.from({length: Math.min(5, h.target)}, (_, i) => {
      const filled = i < Math.round(pct / (100 / Math.min(5, h.target)));
      return filled
        ? `<div class="w-6 h-6 rounded-full bg-primary flex items-center justify-center"><span class="material-symbols-outlined text-on-primary" style="font-size:12px">check</span></div>`
        : `<div class="w-6 h-6 rounded-full bg-surface-variant"></div>`;
    }).join('');

    const statText = isDone
      ? `<span style="display:flex;align-items:center;gap:4px" class="text-primary font-bold text-xs"><span class="material-symbols-outlined" style="font-size:14px">check_circle</span> DONE</span>`
      : `<span class="text-xs font-bold text-on-surface-variant">${h.progress}/${h.target} ${h.unit}</span>`;

    const card = document.createElement('div');
    card.className = 'card';
    card.style.marginBottom = '14px';
    card.innerHTML = `
      <div style="display:flex;justify-content:space-between;align-items:flex-start;margin-bottom:16px">
        <div>
          <div class="text-[10px] font-black uppercase tracking-[.15em] ${h.color} mb-1">${h.emoji} ${h.category}</div>
          <div class="hf text-2xl font-black tracking-tight" style="${isDone ? 'text-decoration:line-through;opacity:.6' : ''}">${h.name}</div>
          <div class="text-on-surface-variant text-xs mt-1">${h.goal}</div>
        </div>
        <button
          class="w-11 h-11 rounded-[14px] ${btnBg} border-none flex items-center justify-center cursor-pointer flex-shrink-0 transition-all"
          style="transition:transform .15s"
          onclick="toggleHabit(${h.id})"
          onmousedown="this.style.transform='scale(0.9)'"
          onmouseup="this.style.transform='scale(1)'"
        >
          <span class="material-symbols-outlined ${btnIconCls} text-[20px]">${icon}</span>
        </button>
      </div>
      <div class="blade mb-3"><div class="bf" style="width:${pct}%;transition:width .4s ease"></div></div>
      <div style="display:flex;justify-content:space-between;align-items:center">
        <div style="display:flex;gap:6px">${dots}</div>
        ${statText}
      </div>
    `;
    container.appendChild(card);
  });
}

function toggleHabit(id) {
  const habits = PM.habits;
  const h = habits.find(x => x.id === id);
  if (!h) return;
  h.done = !h.done;
  if (h.done) h.progress = h.target;
  else h.progress = 0;
  PM.habits = habits;
  renderHabits();

  // Short haptic-style flash feedback
  const btn = event && event.currentTarget;
  if (btn) { btn.style.transform = 'scale(0.85)'; setTimeout(() => btn.style.transform = 'scale(1)', 150); }
}

// ---- ADD HABIT ----
function initAddHabit() {
  // Day chips toggle independently
  document.querySelectorAll('#s-add .day-chip').forEach(chip => {
    chip.addEventListener('click', function() {
      this.classList.toggle('on');
    });
  });

  // Category chips — single select
  document.querySelectorAll('#s-add .cat-chip').forEach(chip => {
    chip.addEventListener('click', function() {
      document.querySelectorAll('#s-add .cat-chip').forEach(c => c.classList.remove('on'));
      this.classList.add('on');
    });
  });

  // Frequency chips — single select
  document.querySelectorAll('#s-add .freq-chip').forEach(chip => {
    chip.addEventListener('click', function() {
      document.querySelectorAll('#s-add .freq-chip').forEach(c => c.classList.remove('on'));
      this.classList.add('on');
    });
  });
}

function createHabit() {
  const nameEl = document.getElementById('new-habit-name');
  const goalEl = document.getElementById('new-habit-goal');
  const name = nameEl ? nameEl.value.trim() : '';
  const goal = goalEl ? goalEl.value.trim() : '';

  if (!name) { nameEl.style.border = '2px solid #ff716c'; nameEl.focus(); return; }

  const catChip = document.querySelector('#s-add .cat-chip.on');
  const cat = catChip ? catChip.textContent.trim() : 'Productivity';
  const emojis = { Productivity:'🔥', Wellness:'💧', Mindset:'📖', Fitness:'🏃', Mindfulness:'🧘' };
  const colors = { Productivity:'text-primary', Wellness:'text-tertiary', Mindset:'text-secondary', Fitness:'text-primary', Mindfulness:'text-tertiary' };

  const habits = PM.habits;
  const newId = Date.now();
  habits.push({
    id: newId, name, category: cat, emoji: emojis[cat] || '⭐',
    goal: goal || 'Complete daily', unit: 'DONE', target: 1,
    done: false, progress: 0, color: colors[cat] || 'text-primary'
  });
  PM.habits = habits;

  if (nameEl) nameEl.value = '';
  if (goalEl) goalEl.value = '';

  // Flash success
  const btn = document.getElementById('create-habit-btn');
  if (btn) { btn.textContent = '✓ HABIT ADDED!'; btn.style.background = '#22c55e'; setTimeout(() => { btn.textContent = 'CREATE HABIT'; btn.style.background = ''; }, 1500); }

  setTimeout(() => navigate('habits'), 800);
}

// ---- BREATHING FIX ----
let breathRunning = false, breathTimer = null;
const PHASES = [
  { label: 'INHALE', seconds: 4, chipId: 'ph-inhale', scale: '1.4' },
  { label: 'HOLD',   seconds: 4, chipId: 'ph-hold',   scale: '1.4' },
  { label: 'EXHALE', seconds: 4, chipId: 'ph-exhale',  scale: '1.0' },
];
let bPhase = 0, bCount = 4, bCycle = 1, bTotalCycles = 3;

function updateBreathUI() {
  const ph = PHASES[bPhase];
  const labelEl = document.getElementById('b-label');
  const countEl = document.getElementById('b-count');
  const outerEl = document.getElementById('b-outer');
  const cycleEl = document.getElementById('b-cycle');

  if (labelEl) labelEl.textContent = ph.label;
  if (countEl) countEl.textContent = bCount;
  if (outerEl) {
    outerEl.style.transition = `transform ${ph.seconds * 0.9}s ease-in-out`;
    outerEl.style.transform = `scale(${ph.scale})`;
    if (bPhase === 2) outerEl.style.opacity = '0.6'; else outerEl.style.opacity = '1';
  }
  document.querySelectorAll('#ph-inhale, #ph-hold, #ph-exhale').forEach(e => e.classList.remove('on'));
  const chip = document.getElementById(ph.chipId);
  if (chip) chip.classList.add('on');
  if (cycleEl) cycleEl.textContent = `Cycle ${bCycle} of ${bTotalCycles}`;
}

function toggleBreath() {
  const btn = document.getElementById('breath-btn');
  if (breathRunning) {
    clearInterval(breathTimer); breathRunning = false;
    if (btn) btn.textContent = 'START';
    const outer = document.getElementById('b-outer');
    if (outer) { outer.style.transform = 'scale(1)'; outer.style.opacity = '0.6'; }
  } else {
    breathRunning = true;
    bPhase = 0; bCount = PHASES[0].seconds; bCycle = 1;
    if (btn) btn.textContent = 'STOP';
    updateBreathUI();
    breathTimer = setInterval(() => {
      bCount--;
      if (bCount <= 0) {
        bPhase++;
        if (bPhase >= PHASES.length) {
          bPhase = 0; bCycle++;
          if (bCycle > bTotalCycles) {
            clearInterval(breathTimer); breathRunning = false;
            if (btn) btn.textContent = 'START';
            const doneEl = document.getElementById('b-label');
            if (doneEl) doneEl.textContent = 'COMPLETE ✓';
            return;
          }
        }
        bCount = PHASES[bPhase].seconds;
      }
      updateBreathUI();
    }, 1000);
  }
}

// ---- SETTINGS PERSISTENCE ----
function initSettings() {
  const s = PM.settings;
  document.querySelectorAll('.setting-tog').forEach(tog => {
    const key = tog.getAttribute('data-key');
    if (s[key] !== undefined) { tog.classList.toggle('on', s[key]); }
    tog.addEventListener('click', function() {
      this.classList.toggle('on');
      const k = this.getAttribute('data-key');
      const cur = PM.settings; cur[k] = this.classList.contains('on'); PM.settings = cur;
    });
  });
}

// ---- SHIELD ROWS FEEDBACK ----
function initShield() {
  document.querySelectorAll('.shield-app-row').forEach(row => {
    row.addEventListener('click', function() {
      this.style.background = 'rgba(255,144,106,0.08)';
      setTimeout(() => this.style.background = '', 300);
    });
  });
}

// ---- INIT ALL ----
document.addEventListener('DOMContentLoaded', function() {
  renderHabits();
  initAddHabit();
  initSettings();
  initShield();

  // FAB goes to add screen
  const fab = document.getElementById('main-fab');
  if (fab) fab.onclick = () => navigate('add');
});

// Re-render habits when navigating to that screen
const _origNavigate = window.navigate;
window.navigate = function(id) {
  _origNavigate(id);
  if (id === 'habits') renderHabits();
};
</script>
"""

# Inject before </body></html>
content = content.replace('</body></html>', LOGIC_JS + '</body></html>')

# Wire up habit list container — replace static habit cards with dynamic container
OLD_HABITS = '''  <!-- habits -->
  {HABIT_CARDS}'''
content = content.replace(
    '{HABIT_CARDS}',
    '<div id="habit-list"></div>'  # rendered by JS
)

# Add id to FAB
content = content.replace(
    'onclick="navigate(\'add\')" class="fab"',
    'id="main-fab" class="fab"'
)

# Add id to hero remaining text
content = content.replace(
    '4 habits remaining ·',
    '<span id="habits-remaining">4 habits remaining</span> ·'
)

# Add id to done stat
content = content.replace(
    '>3<span class="text-base">/7</span><',
    '><span id="stat-done">3/7</span><'
)

# Add data-key to setting toggles so they persist
content = content.replace(
    'Start week from Sunday</span><button class="tog"',
    'Start week from Sunday</span><button class="tog setting-tog" data-key="week-sunday"'
)
content = content.replace(
    'Use 24hr clock</span><button class="tog on"',
    'Use 24hr clock</span><button class="tog on setting-tog" data-key="24hr-clock"'
)
content = content.replace(
    'Haptic Feedback</span><button class="tog on"',
    'Haptic Feedback</span><button class="tog on setting-tog" data-key="haptics"'
)
content = content.replace(
    'Animations</span><button class="tog on"',
    'Animations</span><button class="tog on setting-tog" data-key="animations"'
)

# Add ids to Add Habit inputs
content = content.replace(
    'placeholder="e.g. Deep Work Session"',
    'id="new-habit-name" placeholder="e.g. Deep Work Session"'
)
content = content.replace(
    'placeholder="e.g. 60 mins / 5 km / 20 pages"',
    'id="new-habit-goal" placeholder="e.g. 60 mins / 5 km / 20 pages"'
)

# Add cat-chip class to category chips
for cat in ['Productivity', 'Wellness', 'Mindset', 'Fitness', 'Mindfulness']:
    content = content.replace(
        f'<button class="chip on">{cat}</button>',
        f'<button class="chip on cat-chip">{cat}</button>'
    )
    content = content.replace(
        f'<button class="chip">{cat}</button>',
        f'<button class="chip cat-chip">{cat}</button>'
    )

# Add freq-chip class to frequency chips
for freq in ['Everyday', 'Weekdays', 'Custom']:
    content = content.replace(
        f'<button class="chip on">{freq}</button>',
        f'<button class="chip on freq-chip">{freq}</button>'
    )
    content = content.replace(
        f'<button class="chip">{freq}</button>',
        f'<button class="chip freq-chip">{freq}</button>'
    )

# Add day-chip class to day buttons in Add Habit
content = content.replace(
    'rounded-full bg-primary flex items-center justify-center text-on-primary font-black text-sm">M</div></div>',
    'rounded-full bg-primary flex items-center justify-center text-on-primary font-black text-sm day-chip on" style="cursor:pointer">M</div></div>'
)
for day in ['T', 'W', 'F']:
    content = content.replace(
        f'rounded-full bg-primary flex items-center justify-center text-on-primary font-black text-sm">{day}</div></div>',
        f'rounded-full bg-primary flex items-center justify-center text-on-primary font-black text-sm day-chip on" style="cursor:pointer">{day}</div></div>'
    )
for day in ['S', 'S']:
    content = content.replace(
        f'rounded-full bg-surface-variant flex items-center justify-center text-on-surface-variant font-black text-sm">{day}</div></div>',
        f'rounded-full bg-surface-variant flex items-center justify-center text-on-surface-variant font-black text-sm day-chip" style="cursor:pointer">{day}</div></div>',
        1  # replace only first occurrence
    )

# Wire up CREATE HABIT button
content = content.replace(
    'onclick="navigate(\'habits\')" class="w-full py-4 rounded-2xl bg-primary text-on-primary font-black text-base border-none cursor-pointer tracking-widest">CREATE HABIT</button>',
    'id="create-habit-btn" onclick="createHabit()" class="w-full py-4 rounded-2xl bg-primary text-on-primary font-black text-base border-none cursor-pointer tracking-widest">CREATE HABIT</button>'
)

# Add b-cycle id to breathing cycle label
content = content.replace(
    'Breathwork · Cycle 1 of 3',
    'Breathwork · <span id="b-cycle">Cycle 1 of 3</span>'
)

# Add shield-app-row class to app rows in shield
content = content.replace(
    'class="flex justify-between items-center p-3 bg-surface-container-highest rounded-2xl"',
    'class="shield-app-row flex justify-between items-center p-3 bg-surface-container-highest rounded-2xl" style="cursor:pointer;transition:background .2s"'
)

open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html', 'w', encoding='utf-8').write(content)
print(f"Done! Logic injected. File: {len(content)} bytes")
