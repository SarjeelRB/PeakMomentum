// ============================================================
// NAVIGATION
// ============================================================
function navigate(id) {
  document.querySelectorAll('.screen').forEach(s => s.classList.remove('active'));
  var el = document.getElementById('s-'+id);
  if (el) el.classList.add('active');
  // Sync bottom nav
  document.querySelectorAll('.nav-a').forEach(b => b.classList.toggle('active', b.getAttribute('data-screen') === id));
  // Sync sidebar
  document.querySelectorAll('.sidebar-btn').forEach(b => b.classList.toggle('active', b.getAttribute('data-screen') === id));
  var nav = document.querySelector('nav');
  if (nav) nav.classList.remove('nav-off');
  // Show FAB only on habits screen
  var fab = document.getElementById('add-fab');
  if (fab) fab.style.display = (id === 'habits') ? 'flex' : 'none';
  if (id === 'habits') renderHabits();
  if (id === 'focus') renderFocusStats();
  if (id === 'performance') renderProgress();
  if (id === 'journal') renderJournal();
  if (id === 'coach') COACH.init();
  if (id === 'tracking') TRACK.render();
  if (id === 'breathing') renderBreathingQuote();
  if (id === 'achievements') renderAchievements();
  if (id === 'settings') renderProfile();
  if (id === 'add') renderAddQuote();
}

// Performance tabs
function switchTab(t) {
  document.getElementById('v-hm').style.display = t==='hm'?'block':'none';
  document.getElementById('v-st').style.display = t==='st'?'block':'none';
  document.getElementById('tab-hm').className = 'px-6 py-2 rounded-lg font-bold text-sm tracking-wide transition-all '+(t==='hm'?'bg-surface-container-highest text-primary':'text-on-surface-variant');
  document.getElementById('tab-st').className = 'px-6 py-2 rounded-lg font-bold text-sm tracking-wide transition-all '+(t==='st'?'bg-surface-container-highest text-primary':'text-on-surface-variant');
}

function renderHeatmap(history) {
  var grid = document.getElementById('heatmap');
  if (!grid) return;
  grid.innerHTML = '';
  var today = new Date();
  for (var i = 29; i >= 0; i--) {
    var d = new Date(today);
    d.setDate(today.getDate() - i);
    var key = d.toDateString();
    var entry = history[key];
    var pct = entry ? entry.pct : 0;
    var opacity = pct === 0 ? 0.08 : pct < 50 ? 0.3 : pct < 100 ? 0.65 : 1;
    var cell = document.createElement('div');
    cell.style.cssText = 'aspect-ratio:1/1;border-radius:6px;background:var(--primary);opacity:' + opacity + (pct === 100 ? ';box-shadow:0 0 6px rgba(255,144,106,0.4)' : '');
    cell.title = d.toLocaleDateString('en-US',{month:'short',day:'numeric'}) + ': ' + pct + '%';
    grid.appendChild(cell);
  }
}

function getProgressStats() {
  var habits = PM.habits;
  var history = PM.history;
  var today = new Date().toDateString();
  var todayDone = habits.filter(function(h){ return h.done; }).length;
  var todayTotal = habits.length;
  var todayPct = todayTotal ? Math.round((todayDone / todayTotal) * 100) : 0;

  var orderedDays = Object.keys(history).sort(function(a, b) {
    return new Date(a) - new Date(b);
  });
  var timeline = orderedDays.slice();
  if (!history[today]) timeline.push(today);

  var bestStreak = 0;
  var currentStreak = 0;
  var runningStreak = 0;
  var perfectDays = 0;
  var prevDay = null;

  timeline.forEach(function(dayKey) {
    var isToday = dayKey === today;
    var entry = isToday
      ? { done: todayDone, total: todayTotal, pct: todayPct, frozen: false }
      : history[dayKey];
    var done = entry && typeof entry.done === 'number' ? entry.done : 0;
    var pct = entry && typeof entry.pct === 'number' ? entry.pct : 0;
    var isFrozen = !!(entry && entry.frozen);

    if (!isFrozen && pct === 100 && (!isToday || todayTotal > 0)) {
      perfectDays++;
    }

    if (done > 0 || pct > 0 || isFrozen) {
      if (prevDay) {
        var diff = Math.round((new Date(dayKey) - new Date(prevDay)) / 86400000);
        runningStreak = diff === 1 ? runningStreak + 1 : 1;
      } else {
        runningStreak = 1;
      }
      bestStreak = Math.max(bestStreak, runningStreak);
    } else {
      runningStreak = 0;
    }
    prevDay = dayKey;
  });

  var cursor = new Date(today);
  var todayQualifies = todayDone > 0 || todayPct > 0;
  if (todayQualifies) {
    currentStreak = 1;
  }
  cursor.setDate(cursor.getDate() - 1);
  while (true) {
    var key = cursor.toDateString();
    var entry = history[key];
    if (!entry) break;
    var done = typeof entry.done === 'number' ? entry.done : 0;
    var pct = typeof entry.pct === 'number' ? entry.pct : 0;
    var isFrozen = !!entry.frozen;
    if (done > 0 || pct > 0 || isFrozen) {
      currentStreak++;
      cursor.setDate(cursor.getDate() - 1);
    } else {
      break;
    }
  }

  var sessions = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
  var totalMins = 0;
  sessions.forEach(function(s){ totalMins += s.duration || 0; });

  return {
    todayPct: todayPct,
    todayDone: todayDone,
    todayTotal: todayTotal,
    totalDays: orderedDays.length + (todayTotal ? 1 : 0),
    bestStreak: bestStreak,
    currentStreak: currentStreak,
    perfectDays: perfectDays,
    totalFocusMins: totalMins,
    history: history
  };
}

function renderProgress() {
  var stats = getProgressStats();

  // ── Month label ──
  var monthEl = document.getElementById('perf-month-label');
  if (monthEl) {
    monthEl.textContent = 'Progress Overview · ' + new Date().toLocaleDateString('en-US', { month: 'long', year: 'numeric' });
  }

  // ── Progress quotes ──
  var PROGRESS_QUOTES = [
    'Track it. Improve it. Own it.',
    'What gets measured gets managed.',
    'Every day of data is a day of growth.',
    'Consistency is the compound interest of effort.',
    'Small progress is still progress.',
    'The scoreboard doesn\'t lie. Neither does your streak.',
    'Data doesn\'t motivate. Results do.',
    'You can\'t improve what you don\'t measure.',
    'One percent better every day.',
    'Your history is your best coach.',
  ];
  var pqEl = document.getElementById('progress-quote-text');
  if (pqEl) {
    var pqIdx = new Date().getDate() % PROGRESS_QUOTES.length;
    pqEl.textContent = '\u201C' + PROGRESS_QUOTES[pqIdx] + '\u201D';
  }

  // ── Today + streak + total days ──
  var els = {
    'stat-today-pct': stats.todayPct + '%',
    'stat-streak': stats.bestStreak + ' days',
    'stat-total-days': stats.totalDays + ' days',
    'stat-focus-hours': (stats.totalFocusMins / 60).toFixed(1) + 'h',
    'stat-current-streak': stats.currentStreak + ' days'
  };
  Object.keys(els).forEach(function(id) {
    var el = document.getElementById(id);
    if (el) el.textContent = els[id];
  });

  // ── Focus bar width ──
  var focusBar = document.getElementById('focus-bar');
  if (focusBar) {
    var pct = Math.min((stats.totalFocusMins / (160 * 60)) * 100, 100);
    focusBar.style.width = pct + '%';
  }

  // ── Heatmap — last 30 days ──
  renderHeatmap(stats.history);

  // ── Category breakdown — real data ──
  var catEl = document.getElementById('category-breakdown');
  if (catEl) {
    var habits = PM.habits;
    var history = PM.history;
    var cats = {};
    habits.forEach(function(h) {
      if (!cats[h.category]) cats[h.category] = { done: 0, total: 0 };
      cats[h.category].total++;
      if (h.done) cats[h.category].done++;
    });
    // also count from last 7 days history
    var catColors = {
      Productivity: 'text-primary',
      Wellness: 'text-tertiary',
      Mindset: 'text-secondary',
      Fitness: 'text-primary',
      Mindfulness: 'text-tertiary'
    };
    var catGradients = {
      Wellness: 'linear-gradient(90deg,#f5b2ff,#fc7d75)',
      Mindset: 'linear-gradient(90deg,#fc7d75,#ff906a)',
    };
    if (!Object.keys(cats).length) {
      catEl.innerHTML = '<div style="text-align:center;padding:16px;color:var(--text-sub);font-size:13px">No habits yet</div>';
    } else {
      catEl.innerHTML = Object.keys(cats).map(function(cat) {
        var pct = cats[cat].total ? Math.round((cats[cat].done / cats[cat].total) * 100) : 0;
        var color = catColors[cat] || 'text-primary';
        var grad = catGradients[cat] ? 'background:' + catGradients[cat] : '';
        return '<div>'
          + '<div class="flex justify-between mb-1">'
          + '<span class="text-sm font-bold ' + color + '">' + cat + '</span>'
          + '<span class="text-sm font-black">' + pct + '%</span>'
          + '</div>'
          + '<div class="blade"><div class="bf" style="width:' + pct + '%;' + grad + '"></div></div>'
          + '</div>';
      }).join('');
    }
  }

  // ── Consistency score — last 7 days avg ──
  var history = PM.history;
  var sevenTotal = 0;
  for (var i = 1; i <= 7; i++) {
    var d = new Date();
    d.setDate(d.getDate() - i);
    var entry = history[d.toDateString()];
    sevenTotal += entry ? entry.pct : 0;
  }
  var sevenAvg = Math.round(sevenTotal / 7);
  var consistScore = (sevenAvg / 10).toFixed(1);
  var badge = sevenAvg >= 90 ? 'LEGEND' : sevenAvg >= 75 ? 'ELITE' : sevenAvg >= 60 ? 'RISING' : sevenAvg >= 40 ? 'BUILDING' : 'STARTING';

  var scoreEl = document.getElementById('consistency-score');
  var badgeEl = document.getElementById('consistency-badge');
  var labelEl = document.getElementById('consistency-label');
  if (scoreEl) scoreEl.textContent = consistScore;
  if (badgeEl) badgeEl.textContent = badge;
  if (labelEl) labelEl.textContent = sevenAvg + '% avg completion last 7 days';

  // ── Weekly focus bar chart — real data ──
  var sessions = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
  var today = new Date();
  var dayNames = ['M','T','W','T','F','S','S'];
  var monday = new Date(today);
  monday.setDate(today.getDate() - ((today.getDay() + 6) % 7));
  monday.setHours(0,0,0,0);

  var weekMins = [0,0,0,0,0,0,0];
  sessions.forEach(function(s) {
    var sd = new Date(s.timestamp);
    sd.setHours(0,0,0,0);
    var diff = Math.round((sd - monday) / 86400000);
    if (diff >= 0 && diff < 7) weekMins[diff] += (s.duration || 0);
  });

  var totalWeekMins = weekMins.reduce(function(a,b){ return a+b; }, 0);
  var maxMins = Math.max.apply(null, weekMins) || 1;

  var weekTotalEl = document.getElementById('week-focus-total');
  if (weekTotalEl) {
    if (totalWeekMins >= 60) {
      weekTotalEl.innerHTML = Math.floor(totalWeekMins/60) + '<span class="text-on-surface-variant text-2xl">h</span> ' + (totalWeekMins%60) + '<span class="text-on-surface-variant text-2xl">m</span>';
    } else {
      weekTotalEl.innerHTML = totalWeekMins + '<span class="text-on-surface-variant text-2xl">m</span>';
    }
  }

  var barsEl = document.getElementById('week-focus-bars');
  if (barsEl) {
    barsEl.innerHTML = weekMins.map(function(mins, i) {
      var h = Math.round((mins / maxMins) * 52);
      var isToday = i === (today.getDay() + 6) % 7;
      return '<div class="flex flex-col items-center gap-1 flex-1">'
        + '<div class="w-full rounded-t-md bg-primary" style="height:' + Math.max(h, 3) + 'px;opacity:' + (mins ? (isToday ? '1' : '0.65') : '0.15') + '"></div>'
        + '<span class="text-[9px] text-on-surface-variant font-black">' + dayNames[i] + '</span>'
        + '</div>';
    }).join('');
  }
}

// ============================================================
// FOCUS TIMER
// ============================================================
var focusInterval=null,focusSecs=25*60,focusTotal=25*60,focusRunning=false;
function updateTimerDisplay(){
  var m=String(Math.floor(focusSecs/60)).padStart(2,'0'),s=String(focusSecs%60).padStart(2,'0');
  document.getElementById('timer-display').textContent=m+':'+s;
  document.getElementById('timer-bar').style.width=(focusSecs/focusTotal*100)+'%';
}
function toggleFocus() {
  // If not running, show intention modal first
  if (!focusRunning) {
    // Only show on first press, not resume
    if (focusSecs === focusTotal) {
      INTENT.open();
      return;
    }
  }
  // Normal toggle logic
  if (focusRunning) {
    clearInterval(focusInterval);
    focusRunning = false;
    document.getElementById('focus-btn').textContent = 'RESUME SESSION';
  } else {
    focusRunning = true;
    document.getElementById('focus-btn').textContent = 'PAUSE SESSION';
    INTENT.sessionStart = INTENT.sessionStart || Date.now();
    focusInterval = setInterval(function() {
      if (focusSecs > 0) {
        focusSecs--;
        updateTimerDisplay();
      } else {
        clearInterval(focusInterval);
        focusRunning = false;
        document.getElementById('focus-btn').textContent = 'START SESSION';
        focusSecs = focusTotal;
        updateTimerDisplay();
        // ← Trigger completion flow
        INTENT.onTimerComplete();
      }
    }, 1000);
  }
}
function resetFocus(){clearInterval(focusInterval);focusRunning=false;focusSecs=focusTotal;updateTimerDisplay();document.getElementById('focus-btn').textContent='START SESSION';}
function setTimer(m,btn){resetFocus();focusTotal=m*60;focusSecs=m*60;updateTimerDisplay();document.querySelectorAll('#s-focus .chip').forEach(function(c){c.classList.remove('on');});btn.classList.add('on');}

// ============================================================
// BREATHING
// ============================================================
var breathRunning=false,breathTimer=null;
var PHASES=[{label:'INHALE',seconds:4,chipId:'ph-inhale',scale:'1.4'},{label:'HOLD',seconds:4,chipId:'ph-hold',scale:'1.4'},{label:'EXHALE',seconds:4,chipId:'ph-exhale',scale:'1.0'}];
var bPhase=0,bCount=4,bCycle=1,bTotalCycles=3;
function updateBreathUI(){
  var ph=PHASES[bPhase];
  var lEl=document.getElementById('b-label'),cEl=document.getElementById('b-count'),oEl=document.getElementById('b-outer'),cyEl=document.getElementById('b-cycle');
  if(lEl)lEl.textContent=ph.label;if(cEl)cEl.textContent=bCount;
  if(oEl){oEl.style.transition='transform '+(ph.seconds*0.9)+'s ease-in-out';oEl.style.transform='scale('+ph.scale+')';oEl.style.opacity=bPhase===2?'0.6':'1';}
  document.querySelectorAll('#ph-inhale,#ph-hold,#ph-exhale').forEach(function(e){e.classList.remove('on');});
  var chip=document.getElementById(ph.chipId);if(chip)chip.classList.add('on');
  if(cyEl)cyEl.textContent='Cycle '+bCycle+' of '+bTotalCycles;
}
function toggleBreath(){
  var btn=document.getElementById('breath-btn');
  if(breathRunning){clearInterval(breathTimer);breathRunning=false;if(btn)btn.textContent='START';var o=document.getElementById('b-outer');if(o){o.style.transform='scale(1)';o.style.opacity='0.6';}}
  else{breathRunning=true;bPhase=0;bCount=PHASES[0].seconds;bCycle=1;if(btn)btn.textContent='STOP';updateBreathUI();breathTimer=setInterval(function(){bCount--;if(bCount<=0){bPhase++;if(bPhase>=PHASES.length){bPhase=0;bCycle++;if(bCycle>bTotalCycles){clearInterval(breathTimer);breathRunning=false;if(btn)btn.textContent='START';var d=document.getElementById('b-label');if(d)d.textContent='COMPLETE ✓';return;}}bCount=PHASES[bPhase].seconds;}updateBreathUI();},1000);}
}

// ============================================================
// HABIT NOTES / JOURNAL SYSTEM
// ============================================================

var NJ = {
  currentHabitId: null,
  currentRating:  0,
  currentTags:    [],

  get notes() {
    return JSON.parse(localStorage.getItem('pm-notes') || '{}');
  },
  save: function(notes) {
    localStorage.setItem('pm-notes', JSON.stringify(notes));
  },

  // Get all notes for a specific habit
  getForHabit: function(habitId) {
    var notes = this.notes;
    return (notes[habitId] || []).sort(function(a, b) {
      return new Date(b.date) - new Date(a.date);
    });
  },

  // Get all notes grouped by date for journal view
  getByDate: function() {
    var notes  = this.notes;
    var byDate = {};
    var habits = PM.habits;

    Object.keys(notes).forEach(function(hId) {
      var habit = habits.find(function(h) { return String(h.id) === String(hId); });
      if (!habit) return;
      (notes[hId] || []).forEach(function(entry) {
        if (!byDate[entry.date]) byDate[entry.date] = [];
        byDate[entry.date].push({
          habit:   habit,
          entry:   entry
        });
      });
    });
    return byDate;
  },

  // Count notes for a habit
  countForHabit: function(habitId) {
    return (this.notes[habitId] || []).length;
  },

  // Delete a specific note
  deleteNote: function(habitId, noteId) {
    var notes = this.notes;
    if (!notes[habitId]) return;
    notes[habitId] = notes[habitId].filter(function(n) { return n.id !== noteId; });
    this.save(notes);
  }
};

function openNoteModal(habitId) {
  NJ.currentHabitId = habitId;
  NJ.currentRating  = 0;
  NJ.currentTags    = [];

  var habit = PM.habits.find(function(h) { return h.id === habitId; });
  if (!habit) return;

  // Header
  var emojiEl = document.getElementById('nm-emoji');
  var nameEl  = document.getElementById('nm-name');
  var dateEl  = document.getElementById('nm-date');
  if (emojiEl) emojiEl.textContent = habit.emoji;
  if (nameEl)  nameEl.textContent  = habit.name;
  if (dateEl)  dateEl.textContent  = new Date().toDateString();

  // Reset stars
  document.querySelectorAll('.note-star').forEach(function(s) {
    s.classList.remove('on');
  });

  // Reset tags
  document.querySelectorAll('#nm-tags .note-tag').forEach(function(t) {
    t.classList.remove('selected');
  });

  // Reset textarea
  var ta = document.getElementById('nm-text');
  if (ta) {
    ta.value = '';
    ta.addEventListener('input', function() {
      var cc = document.getElementById('nm-char');
      if (cc) cc.textContent = this.value.length;
    });
  }
  var cc = document.getElementById('nm-char');
  if (cc) cc.textContent = '0';

  // Load past notes for this habit
  renderNoteHistory(habitId);

  document.getElementById('note-modal-overlay').classList.add('open');

  // Focus textarea after animation
  setTimeout(function() { if (ta) ta.focus(); }, 350);
}

function closeNoteModal() {
  document.getElementById('note-modal-overlay').classList.remove('open');
  NJ.currentHabitId = null;
  NJ.currentRating  = 0;
  NJ.currentTags    = [];
}

function setNoteRating(val) {
  NJ.currentRating = val;
  document.querySelectorAll('.note-star').forEach(function(s) {
    var v = parseInt(s.getAttribute('data-val'));
    s.classList.toggle('on', v <= val);
  });
}

function toggleNoteTag(el) {
  el.classList.toggle('selected');
  var tag  = el.textContent.trim();
  var idx  = NJ.currentTags.indexOf(tag);
  if (idx === -1) NJ.currentTags.push(tag);
  else NJ.currentTags.splice(idx, 1);
}

function saveNote() {
  var ta   = document.getElementById('nm-text');
  var text = ta ? ta.value.trim() : '';

  if (!text && NJ.currentRating === 0 && !NJ.currentTags.length) {
    if (ta) {
      ta.style.borderColor = '#ff716c';
      ta.focus();
      setTimeout(function() { ta.style.borderColor = ''; }, 1500);
    }
    return;
  }

  var notes  = NJ.notes;
  var hId    = NJ.currentHabitId;
  if (!notes[hId]) notes[hId] = [];

  var entry = {
    id:     Date.now(),
    date:   new Date().toDateString(),
    ts:     Date.now(),
    text:   text,
    rating: NJ.currentRating,
    tags:   NJ.currentTags.slice()
  };

  notes[hId].unshift(entry);
  NJ.save(notes);

  // Confirm animation
  var btn = document.querySelector('.note-save-btn');
  if (btn) {
    btn.textContent       = '✓ NOTE SAVED!';
    btn.style.background  = '#22c55e';
    btn.style.color       = '#052e16';
    setTimeout(function() {
      btn.textContent      = 'SAVE NOTE';
      btn.style.background = '';
      btn.style.color      = '';
    }, 1200);
  }

  // Refresh history inside modal
  setTimeout(function() {
    if (ta) ta.value = '';
    var cc = document.getElementById('nm-char');
    if (cc) cc.textContent = '0';
    setNoteRating(0);
    document.querySelectorAll('#nm-tags .note-tag').forEach(function(t) {
      t.classList.remove('selected');
    });
    NJ.currentTags  = [];
    NJ.currentRating = 0;
    renderNoteHistory(hId);
  }, 400);

  // Refresh habit list to update note count
  setTimeout(function() { renderHabits(); }, 500);
}

function renderNoteHistory(habitId) {
  var histEl = document.getElementById('nm-history');
  if (!histEl) return;

  var entries = NJ.getForHabit(habitId);
  if (!entries.length) {
    histEl.innerHTML = '';
    return;
  }

  histEl.innerHTML =
    '<div class="note-history-title">Previous Notes (' + entries.length + ')</div>'
    + entries.slice(0, 5).map(function(e) {
        var stars = e.rating
          ? Array(e.rating).fill('⭐').join('') + Array(5 - e.rating).fill('✩').join('')
          : '';
        var tagsHtml = (e.tags || []).map(function(t) {
          return '<span class="note-entry-tag">' + t + '</span>';
        }).join('');
        return '<div class="note-entry">'
          + '<button class="note-delete-btn" onclick="deleteNoteEntry(' + habitId + ',' + e.id + ')" title="Delete">'
          + '<span class="material-symbols-outlined" style="font-size:16px">delete</span>'
          + '</button>'
          + '<div class="note-entry-header">'
          + '<span class="note-entry-date">' + e.date + '</span>'
          + (stars ? '<span class="note-entry-stars">' + stars + '</span>' : '')
          + '</div>'
          + (e.text ? '<div class="note-entry-text">' + e.text + '</div>' : '')
          + (tagsHtml ? '<div class="note-entry-tags">' + tagsHtml + '</div>' : '')
          + '</div>';
      }).join('');
}

function deleteNoteEntry(habitId, noteId) {
  NJ.deleteNote(habitId, noteId);
  renderNoteHistory(habitId);
  renderHabits();
}

// ── Journal Screen renderer ──
function renderJournal() {
  // ── Journal quote ──
  var JOURNAL_QUOTES = [
    'The unexamined habit is not worth keeping.',
    'Writing about your habits makes them real.',
    'Reflection is the most underrated habit of all.',
    'Your journal is proof you showed up.',
    'Note what worked. Repeat it tomorrow.',
    'A few honest words a day builds self-awareness.',
    'Track your feelings, not just your actions.',
    'The habit log never lies.',
    'Write it down. Make it count.',
    'Every entry is a data point toward a better you.',
    'Journaling turns experience into insight.',
    'Your notes today are your coach tomorrow.',
  ];
  var jqEl = document.getElementById('journal-quote-text');
  if (jqEl) {
    var jqIdx = new Date().getDate() % JOURNAL_QUOTES.length;
    jqEl.textContent = '\u201C' + JOURNAL_QUOTES[jqIdx] + '\u201D';
  }

  var container = document.getElementById('journal-feed');
  if (!container) return;

  var byDate = NJ.getByDate();
  var dates  = Object.keys(byDate).sort(function(a, b) {
    return new Date(b) - new Date(a);
  });

  if (!dates.length) {
    container.innerHTML =
      '<div style="text-align:center;padding:60px 20px">'
      + '<div style="font-size:48px;margin-bottom:16px">📓</div>'
      + '<div style="font-family:Epilogue,sans-serif;font-size:22px;font-weight:900;margin-bottom:8px">No notes yet</div>'
      + '<div style="font-size:14px;color:var(--text-sub)">After completing a habit, tap the note icon to log how it felt.</div>'
      + '</div>';
    return;
  }

  container.innerHTML = dates.map(function(date) {
    var items = byDate[date];
    var rows  = items.map(function(item) {
      var stars = item.entry.rating
        ? Array(item.entry.rating).fill('⭐').join('')
        : '';
      return '<div class="journal-habit-note-row">'
        + '<div class="journal-note-emoji">' + item.habit.emoji + '</div>'
        + '<div class="journal-note-content">'
        + '<div class="journal-note-name">' + item.habit.name + '</div>'
        + (item.entry.text
            ? '<div class="journal-note-text">' + item.entry.text + '</div>'
            : '<div class="journal-note-text" style="font-style:italic">'
              + (item.entry.tags || []).join(' · ') + '</div>')
        + '</div>'
        + (stars ? '<div class="journal-note-stars">' + stars + '</div>' : '')
        + '</div>';
    }).join('');

    return '<div class="journal-entry-card">'
      + '<div class="journal-entry-day">' + date + '</div>'
      + rows
      + '</div>';
  }).join('');
}

// Close on overlay click
document.getElementById('note-modal-overlay').addEventListener('click', function(e) {
  if (e.target === this) closeNoteModal();
});

// ============================================================
// DATA STORE
// ============================================================
var PM = {
  get habits(){return JSON.parse(localStorage.getItem('pm-habits')||'null')||PM.defaultHabits();},
  set habits(v){localStorage.setItem('pm-habits',JSON.stringify(v));},
  get settings(){return JSON.parse(localStorage.getItem('pm-settings')||'{}');},
  set settings(v){localStorage.setItem('pm-settings',JSON.stringify(v));},
  get trackingUsers(){return JSON.parse(localStorage.getItem('pm-tracking-users')||'[]');},
  set trackingUsers(v){localStorage.setItem('pm-tracking-users',JSON.stringify(v));},
  get lastReset(){return localStorage.getItem('pm-last-reset')||'';},
  set lastReset(v){localStorage.setItem('pm-last-reset',v);},
  get history(){return JSON.parse(localStorage.getItem('pm-history')||'{}');},
  set history(v){localStorage.setItem('pm-history',JSON.stringify(v));},
  defaultHabits:function(){return[
    {id:1,name:'Deep Work Session',category:'Productivity',emoji:'🔥',goal:'60 mins focus',unit:'MIN',target:60,done:false,progress:45,color:'text-primary'},
    {id:2,name:'Hydrate Well',category:'Wellness',emoji:'💧',goal:'2.5 Liters',unit:'L',target:2.5,done:false,progress:1.0,color:'text-tertiary'},
    {id:3,name:'Evening Reading',category:'Mindset',emoji:'📖',goal:'20 Pages',unit:'PGS',target:20,done:false,progress:0,color:'text-secondary'},
    {id:4,name:'Morning Run',category:'Fitness',emoji:'🏃',goal:'5 km',unit:'KM',target:5,done:true,progress:5,color:'text-primary'},
    {id:5,name:'Meditation',category:'Mindfulness',emoji:'🧘',goal:'10 mins',unit:'MIN',target:10,done:false,progress:0,color:'text-tertiary'},
  ];}
};

var trackingUnlockTimer = null;

function escapeHtml(str){
  return String(str).replace(/[&<>"']/g,function(ch){
    return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[ch];
  });
}

function getTrackingUsers(){
  return PM.trackingUsers;
}

function setTrackingUsers(users){
  PM.trackingUsers = users;
}

function addTrackingUser(){
  var input=document.getElementById('track-username');
  if(!input)return;
  var username=input.value.trim();
  if(!username)return;
  var users=getTrackingUsers();
  users.push({id:Date.now(),name:username,allowView:true,allowLimits:false,limit:120,used:Math.floor(Math.random()*100)});
  setTrackingUsers(users);
  input.value='';
  renderTracking();
}

function renderTracking(){
  var list=document.getElementById('tracking-list');
  if(!list)return;
  var users=getTrackingUsers();
  if(!users.length){
    list.innerHTML='<div class="text-sm text-on-surface-variant" style="padding:8px 2px">No users added yet. Add one to start tracking.</div>';
    checkLimit();
    return;
  }
  list.innerHTML=users.map(function(u,i){
    return '<div class="leader">'
      +'<div><div class="font-bold">'+escapeHtml(u.name)+'</div><div class="text-[11px] text-on-surface-variant">'+u.used+'m / '+u.limit+'m</div></div>'
      +'<div class="flex items-center gap-2">'
      +'<div class="tog '+(u.allowView?'on':'')+'" onclick="toggleView('+i+')" title="Allow view"></div>'
      +'<div class="tog '+(u.allowLimits?'on':'')+'" onclick="toggleLimit('+i+')" title="Allow limits"></div>'
      +'<button onclick="openTracking('+i+')" class="btn-secondary">View</button>'
      +'</div></div>';
  }).join('');
  checkLimit();
}

function toggleView(i){
  var users=getTrackingUsers();
  if(!users[i])return;
  users[i].allowView=!users[i].allowView;
  setTrackingUsers(users);
  renderTracking();
}

function toggleLimit(i){
  var users=getTrackingUsers();
  if(!users[i])return;
  users[i].allowLimits=!users[i].allowLimits;
  setTrackingUsers(users);
  renderTracking();
}

function openTracking(i){
  var users=getTrackingUsers();
  var u=users[i];
  if(!u)return;
  if(!u.allowView){
    alert('Access not allowed');
    return;
  }
  alert(u.name+"'s Data:\nScreen Time: "+u.used+"m\nLimit: "+u.limit+"m\nLimits: "+(u.allowLimits?'Enabled':'Disabled'));
}

function checkLimit(){
  var unlockUntil=Number(localStorage.getItem('pm-tracking-unlock-until')||'0');
  if(Date.now()<unlockUntil){
    hideBlockScreen();
    scheduleBlockRecheck(unlockUntil-Date.now());
    return;
  }
  var blockedUser=getTrackingUsers().find(function(u){return u.allowLimits && u.used>=u.limit;});
  if(blockedUser)showBlockScreen(blockedUser);
  else hideBlockScreen();
}

function showBlockScreen(user){
  var overlay=document.getElementById('block-screen');
  if(!overlay)return;
  var userLabel=document.getElementById('block-user-label');
  var copy=document.getElementById('block-limit-copy');
  if(userLabel)userLabel.textContent=user.name+' has hit the limit.';
  if(copy)copy.textContent='Screen Time: '+user.used+'m / '+user.limit+'m. Take control. Earn your time.';
  overlay.style.display='flex';
}

function hideBlockScreen(){
  var overlay=document.getElementById('block-screen');
  if(overlay)overlay.style.display='none';
}

function scheduleBlockRecheck(delay){
  if(trackingUnlockTimer)clearTimeout(trackingUnlockTimer);
  trackingUnlockTimer=setTimeout(function(){
    localStorage.removeItem('pm-tracking-unlock-until');
    checkLimit();
  },Math.max(0,delay));
}

function completeTask(){
  var tenMinutes=10*60*1000;
  localStorage.setItem('pm-tracking-unlock-until',String(Date.now()+tenMinutes));
  alert('Task completed! 10 min unlocked');
  hideBlockScreen();
  scheduleBlockRecheck(tenMinutes);
}

function closeApp(){
  hideBlockScreen();
}

function dailyReset() {
  var today = new Date().toDateString();
  if (PM.lastReset === today) return;

  var habits = PM.habits;
  var yesterday = PM.lastReset;
  if (yesterday) {
    var done = habits.filter(function(h){ return h.done; }).length;
    var total = habits.length;
    var hist = PM.history;
    hist[yesterday] = {
      done: done,
      total: total,
      pct: total ? Math.round((done / total) * 100) : 0
    };
    PM.history = hist;
  }

  habits.forEach(function(h){
    h.done = false;
    h.progress = 0;
  });
  PM.habits = habits;
  PM.lastReset = today;
}

// ============================================================
// HABIT RENDERING
// ============================================================
function renderHabits() {
  loadAIQuote();
  var habits = PM.habits;
  var container = document.getElementById('habit-list');
  if (!container) return;
  container.innerHTML = '';
  renderFreezeBar();

  // ── Daily quote ──
  var HABIT_QUOTES = [
    'Small habits, big life. One rep at a time.',
    'Consistency beats intensity. Show up today.',
    'You don\'t rise to the level of your goals. You fall to the level of your systems.',
    'The secret to getting ahead is getting started.',
    'Win the morning. Win the day.',
    'Discipline is choosing what you want most over what you want now.',
    'Every action is a vote for the person you want to become.',
    'Don\'t break the chain.',
    'Progress, not perfection.',
    'One habit at a time. One day at a time.',
    'Your future self is watching you right now.',
    'Make it so easy you can\'t say no.',
    'Motivation gets you started. Habit keeps you going.',
    'The best time to build a habit was yesterday. The second best is now.',
  ];
  var quoteEl = document.getElementById('daily-quote-text');
  if (quoteEl) {
    var qIdx = new Date().getDate() % HABIT_QUOTES.length;
    quoteEl.textContent = '\u201C' + HABIT_QUOTES[qIdx] + '\u201D';
  }

  // ── Today date label ──
  var dateEl = document.getElementById('today-date-label');
  if (dateEl) {
    dateEl.textContent = new Date().toLocaleDateString('en-US', {
      weekday: 'long', month: 'long', day: 'numeric'
    });
  }

  // ── Real streak label ──
  var streakData = getProgressStats();
  var streakLbl = document.getElementById('habit-streak-label');
  if (streakLbl) {
    streakLbl.textContent = streakData.currentStreak + '-day streak 🔥';
  }

  // ── Real week strip ──
  var strip = document.getElementById('week-strip');
  if (strip) {
    var today = new Date();
    var dayOfWeek = today.getDay();
    var monday = new Date(today);
    monday.setDate(today.getDate() - ((dayOfWeek + 6) % 7));
    var dayNames = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    strip.innerHTML = dayNames.map(function(name, i) {
      var d = new Date(monday);
      d.setDate(monday.getDate() + i);
      var isToday = d.toDateString() === today.toDateString();
      var isPast = d < today && !isToday;
      var histKey = d.toDateString();
      var histEntry = PM.history[histKey];
      var isDone = histEntry && histEntry.pct === 100;
      var bg = isToday
        ? 'bg-surface-container-highest text-primary border border-primary'
        : isDone
          ? 'bg-primary text-on-primary'
          : isPast
            ? 'bg-surface-container text-on-surface-variant opacity-50'
            : 'bg-surface-container text-on-surface-variant';
      return '<div class="flex flex-col items-center gap-1 flex-shrink-0">'
        + '<span class="text-[9px] font-black text-on-surface-variant uppercase tracking-wider">' + name + '</span>'
        + '<div class="w-9 h-9 rounded-full flex items-center justify-center font-bold text-sm ' + bg + '">' + d.getDate() + '</div>'
        + '</div>';
    }).join('');
  }

  if (!habits.length) {
    container.innerHTML = '<div class="card text-center py-8">'
      + '<div class="text-4xl mb-3">🚀</div>'
      + '<div class="hf text-xl font-black mb-1">No habits yet</div>'
      + '<div class="text-on-surface-variant text-sm mb-4">Start from a template or build your own</div>'
      + '<button onclick="TPL.open()" style="padding:12px 24px;border-radius:14px;background:var(--primary);color:var(--primary-dark);font-weight:900;font-size:13px;border:none;cursor:pointer;letter-spacing:0.06em">BROWSE TEMPLATES</button>'
      + '</div>';
    return;
  }

  var done = habits.filter(function(h) { return h.done; }).length;
  var total = habits.length;
  var remaining = total - done;
  var el = document.getElementById('habits-remaining');
  if (el) el.textContent = remaining + ' habit' + (remaining !== 1 ? 's' : '') + ' remaining';
  var doneEl = document.getElementById('stat-done');
  if (doneEl) doneEl.textContent = done + '/' + total;

  var stacks = getStacks();

  // Build an ordered list respecting stacks: walk chains
  var incomingEdge = {};
  Object.keys(stacks).forEach(function(srcId){
    incomingEdge[stacks[srcId]] = parseInt(srcId);
  });
  var ordered = [];
  var visited = {};
  habits.forEach(function(h){
    if (!incomingEdge[h.id]) {
      var cur = h;
      while (cur && !visited[cur.id]) {
        visited[cur.id] = true;
        ordered.push(cur);
        var nextId = stacks[cur.id];
        cur = nextId ? habits.find(function(x){ return x.id === nextId; }) : null;
      }
    }
  });
  habits.forEach(function(h){
    if (!visited[h.id]) ordered.push(h);
  });

  ordered.forEach(function(h, idx) {
    var pct = Math.min(100, Math.round((h.progress / h.target) * 100));
    var isDone = h.done;
    var icon = isDone ? 'check' : (h.progress > 0 ? 'add' : 'play_arrow');
    var btnBg = isDone ? 'bg-primary' : 'bg-surface-variant';
    var btnIconCls = isDone ? 'text-on-primary' : 'text-primary';
    var stackedToId = stacks[h.id];
    var stackedToHabit = stackedToId ? habits.find(function(x) { return x.id === stackedToId; }) : null;

    var dots = Array.from({length: Math.min(5, h.target)}, function(_, i) {
      var filled = i < Math.round(pct / (100 / Math.min(5, h.target)));
      return filled
        ? '<div class="w-6 h-6 rounded-full bg-primary flex items-center justify-center"><span class="material-symbols-outlined text-on-primary" style="font-size:12px">check</span></div>'
        : '<div class="w-6 h-6 rounded-full bg-surface-variant"></div>';
    }).join('');

    var statText = isDone
      ? '<span style="display:flex;align-items:center;gap:4px" class="text-primary font-bold text-xs"><span class="material-symbols-outlined" style="font-size:14px">check_circle</span> DONE</span>'
      : '<span class="text-xs font-bold text-on-surface-variant">' + h.progress + '/' + h.target + ' ' + h.unit + '</span>';

    // Note indicator
    var noteCount = NJ.countForHabit(h.id);
    var noteBtn = '<button class="habit-note-indicator" onclick="openNoteModal(' + h.id + ')">'
      + '<span class="material-symbols-outlined">edit_note</span>'
      + (noteCount ? noteCount + ' note' + (noteCount !== 1 ? 's' : '') : 'Add note')
      + '</button>';

    // Stack button in card footer
    var stackBtn = stackedToHabit
      ? '<div style="display:flex;align-items:center;gap:6px;margin-top:12px;padding-top:12px;border-top:1px solid var(--border)">'
        + '<span class="material-symbols-outlined" style="font-size:14px;color:var(--primary)">link</span>'
        + '<span style="font-size:11px;color:var(--text-sub)">Then: <span style="color:var(--primary);font-weight:700">' + stackedToHabit.emoji + ' ' + stackedToHabit.name + '</span></span>'
        + '<button class="unstack-btn" onclick="removeStack(' + h.id + ')">✕</button>'
        + '</div>'
      : '<div style="margin-top:12px;padding-top:12px;border-top:1px solid var(--border)">'
        + '<button onclick="openStackModal(' + h.id + ')" style="background:none;border:none;cursor:pointer;display:flex;align-items:center;gap:6px;color:var(--text-sub);font-size:11px;font-weight:700;letter-spacing:0.05em;text-transform:uppercase">'
        + '<span class="material-symbols-outlined" style="font-size:15px">add_link</span> Stack a habit after this'
        + '</button>'
        + '</div>';

    var wrapper = document.createElement('div');
    wrapper.className = 'habit-card-wrapper';

    var card = document.createElement('div');
    card.className = 'card';
    card.style.marginBottom = '0';
    card.innerHTML =
      (stackedToHabit ? '<div class="stack-badge">⛓ STACKED</div>' : '')
      + '<div style="display:flex;justify-content:space-between;align-items:flex-start;margin-bottom:16px">'
      + '<div style="flex:1">'
      + '<div class="text-[10px] font-black uppercase tracking-[.15em] ' + h.color + ' mb-1">' + escapeHtml(h.emoji) + ' ' + escapeHtml(h.category) + '</div>'
      + '<div class="hf text-2xl font-black tracking-tight" style="' + (isDone ? 'text-decoration:line-through;opacity:.6' : '') + '">' + escapeHtml(h.name) + '</div>'
      + '<div class="text-on-surface-variant text-xs mt-1">' + escapeHtml(h.goal) + '</div>'
      + '</div>'
      + '<div style="display:flex;flex-direction:column;gap:8px;align-items:flex-end;flex-shrink:0">'
      + '<button class="w-11 h-11 rounded-[14px] ' + btnBg + ' border-none flex items-center justify-center cursor-pointer" onclick="toggleHabit(' + h.id + ')">'
      + '<span class="material-symbols-outlined ' + btnIconCls + ' text-[20px]">' + icon + '</span>'
      + '</button>'
      + (isDone ? '' : '<button class="w-11 h-11 rounded-[14px] bg-surface-variant border-none flex items-center justify-center cursor-pointer" onclick="incrementHabit(' + h.id + ')">'
      + '<span class="material-symbols-outlined text-primary text-[20px]">add</span>'
      + '</button>')
      + '</div>'
      + '</div>'
      + '<div class="blade mb-3"><div class="bf" style="width:' + pct + '%;transition:width .4s ease"></div></div>'
      + '<div style="display:flex;justify-content:space-between;align-items:center">'
      + '<div style="display:flex;gap:6px">' + dots + '</div>'
      + '<div style="display:flex;align-items:center;gap:8px">'
      + statText
      + noteBtn
      + '<button onclick="deleteHabit(' + h.id + ')" style="background:none;border:none;cursor:pointer;padding:4px;" title="Delete">'
      + '<span class="material-symbols-outlined text-[18px]" style="color:#ff716c">delete</span>'
      + '</button>'
      + '</div>'
      + '</div>'
      + stackBtn;

    wrapper.appendChild(card);

    // Add chain connector between stacked habits
    var nextHabit = ordered[idx + 1];
    var isStackedToNext = nextHabit && stacks[h.id] === nextHabit.id;

    if (isStackedToNext) {
      var connector = document.createElement('div');
      connector.className = 'stack-connector';
      connector.innerHTML =
        '<div class="stack-line"></div>'
        + '<div class="stack-arrow">'
        + '<span class="material-symbols-outlined" style="font-size:14px;color:var(--primary)">arrow_downward</span>'
        + '<span>Then do this</span>'
        + '</div>';
      wrapper.appendChild(connector);
    } else {
      // Normal spacing
      wrapper.style.marginBottom = '14px';
    }

    container.appendChild(wrapper);
  });
}
function toggleHabit(id){
  var habits = PM.habits;
  var h = habits.find(function(x){ return x.id === id; });
  if (!h) return;
  h.done = !h.done;
  h.progress = h.done ? h.target : 0;
  PM.habits = habits;
  renderHabits();
}
function incrementHabit(id){
  var habits = PM.habits;
  var h = habits.find(function(x){ return x.id === id; });
  if (!h || h.done) return;
  var step = h.target <= 5 ? 0.5 : 1;
  h.progress = Math.min(h.target, Math.round((h.progress + step) * 10) / 10);
  if (h.progress >= h.target) {
    h.done = true;
    h.progress = h.target;
  }
  PM.habits = habits;
  renderHabits();
}
function deleteHabit(id){
  if (!confirm('Delete this habit?')) return;
  var habits = PM.habits.filter(function(x){ return x.id !== id; });
  PM.habits = habits;
  // Also clean up any stacks referencing this id
  var stacks = getStacks();
  delete stacks[id];
  Object.keys(stacks).forEach(function(k){
    if (stacks[k] === id) delete stacks[k];
  });
  saveStacks(stacks);
  renderHabits();
}

// ============================================================
// HABIT STACKING SYSTEM
// ============================================================

var stackSourceId = null;
var stackSelectedId = null;

function getStacks() {
  return JSON.parse(localStorage.getItem('pm-stacks') || '{}');
}

function saveStacks(stacks) {
  localStorage.setItem('pm-stacks', JSON.stringify(stacks));
}

function openStackModal(sourceId) {
  stackSourceId = sourceId;
  stackSelectedId = null;

  var habits = PM.habits;
  var sourceHabit = habits.find(function(h) { return h.id === sourceId; });
  if (!sourceHabit) return;

  var nameEl = document.getElementById('stack-source-name');
  if (nameEl) nameEl.textContent = sourceHabit.name;

  var stacks = getStacks();
  var alreadyStacked = Object.values(stacks);

  var list = document.getElementById('stack-options-list');
  if (!list) return;

  var others = habits.filter(function(h) {
    return h.id !== sourceId && stacks[sourceId] !== h.id;
  });

  if (!others.length) {
    list.innerHTML = '<div style="text-align:center;padding:20px;color:var(--text-sub);font-size:13px">No other habits to stack with.</div>';
  } else {
    list.innerHTML = others.map(function(h) {
      return '<div class="stack-habit-option" id="sopt-' + h.id + '" onclick="selectStackOption(' + h.id + ')">'
        + '<div class="emoji">' + escapeHtml(h.emoji) + '</div>'
        + '<div class="info">'
        + '<div class="name">' + escapeHtml(h.name) + '</div>'
        + '<div class="cat">' + escapeHtml(h.category) + ' · ' + escapeHtml(h.goal) + '</div>'
        + '</div>'
        + '<span class="material-symbols-outlined" style="color:var(--text-sub);font-size:18px">radio_button_unchecked</span>'
        + '</div>';
    }).join('');
  }

  var confirmBtn = document.getElementById('stack-confirm-btn');
  if (confirmBtn) confirmBtn.disabled = true;

  document.getElementById('stack-modal-overlay').classList.add('open');
}

function selectStackOption(id) {
  stackSelectedId = id;
  document.querySelectorAll('.stack-habit-option').forEach(function(el) {
    el.classList.remove('selected');
    var icon = el.querySelector('.material-symbols-outlined');
    if (icon) icon.textContent = 'radio_button_unchecked';
  });
  var selected = document.getElementById('sopt-' + id);
  if (selected) {
    selected.classList.add('selected');
    var icon = selected.querySelector('.material-symbols-outlined');
    if (icon) icon.textContent = 'radio_button_checked';
  }
  var confirmBtn = document.getElementById('stack-confirm-btn');
  if (confirmBtn) confirmBtn.disabled = false;
}

function confirmStack() {
  if (!stackSourceId || !stackSelectedId) return;
  var stacks = getStacks();
  stacks[stackSourceId] = stackSelectedId;
  saveStacks(stacks);
  closeStackModal();
  renderHabits();
}

function removeStack(sourceId) {
  var stacks = getStacks();
  delete stacks[sourceId];
  saveStacks(stacks);
  renderHabits();
}

function closeStackModal() {
  document.getElementById('stack-modal-overlay').classList.remove('open');
  stackSourceId = null;
  stackSelectedId = null;
}

// Close on overlay click
document.getElementById('stack-modal-overlay').addEventListener('click', function(e) {
  if (e.target === this) closeStackModal();
});

// ============================================================
// ADD HABIT
// ============================================================
function renderAddQuote() {
  var ADD_QUOTES = [
    'The best way to write the future is to design your daily habits.',
    'Forming a habit is the art of starting small and staying consistent.',
    'A new habit is a new pathway to your ultimate potential.',
    'Design your environment to make good habits inevitable.',
    'You don\'t need magic to start, you just need a plan.',
    'Your daily choices shape your future identity.',
    'Start where you are. Use what you have. Do what you can.',
    'Great things are done by a series of small things brought together.'
  ];
  var aqEl = document.getElementById('add-quote-text');
  if (aqEl) {
    var aqIdx = new Date().getDate() % ADD_QUOTES.length;
    aqEl.textContent = '“' + ADD_QUOTES[aqIdx] + '”';
  }
}
function initAddHabit(){
  renderAddQuote();
  document.querySelectorAll('#s-add .day-chip').forEach(function(chip){chip.addEventListener('click',function(){this.classList.toggle('on');});});
  document.querySelectorAll('#s-add .cat-chip').forEach(function(chip){chip.addEventListener('click',function(){document.querySelectorAll('#s-add .cat-chip').forEach(function(c){c.classList.remove('on');});this.classList.add('on');});});
  document.querySelectorAll('#s-add .freq-chip').forEach(function(chip){chip.addEventListener('click',function(){document.querySelectorAll('#s-add .freq-chip').forEach(function(c){c.classList.remove('on');});this.classList.add('on');});});
}
function createHabit(){
  var nameEl=document.getElementById('new-habit-name'),goalEl=document.getElementById('new-habit-goal');
  var name=nameEl?nameEl.value.trim():'',goal=goalEl?goalEl.value.trim():'';
  if(!name){nameEl.style.border='2px solid #ff716c';nameEl.focus();return;}
  var catChip=document.querySelector('#s-add .cat-chip.on'),cat=catChip?catChip.textContent.trim():'Productivity';
  var emojis={Productivity:'🔥',Wellness:'💧',Mindset:'📖',Fitness:'🏃',Mindfulness:'🧘'};
  var colors={Productivity:'text-primary',Wellness:'text-tertiary',Mindset:'text-secondary',Fitness:'text-primary',Mindfulness:'text-tertiary'};
  var emojiInput=document.getElementById('selected-emoji');
  var chosenEmoji=(emojiInput&&emojiInput.value)?emojiInput.value:(emojis[cat]||'⭐');
  var habits=PM.habits;
  habits.push({id:Date.now(),name:name,category:cat,emoji:chosenEmoji,goal:goal||'Complete daily',unit:'DONE',target:1,steps:selectedSteps||3,done:false,progress:0,color:colors[cat]||'text-primary'});
  PM.habits=habits;
  if(nameEl)nameEl.value='';if(goalEl)goalEl.value='';
  pickEmoji('🔥',true);
  var btn=document.getElementById('create-habit-btn');
  if(btn){btn.textContent='✓ HABIT ADDED!';btn.style.background='#22c55e';setTimeout(function(){btn.textContent='CREATE HABIT';btn.style.background='';},1500);}
  setTimeout(function(){navigate('habits');},800);
}

// ============================================================
// SETTINGS
// ============================================================
function initSettings(){
  var s=PM.settings;
  document.querySelectorAll('.setting-tog').forEach(function(tog){
    var key=tog.getAttribute('data-key');if(s[key]!==undefined)tog.classList.toggle('on',s[key]);
    tog.addEventListener('click',function(){this.classList.toggle('on');var k=this.getAttribute('data-key'),cur=PM.settings;cur[k]=this.classList.contains('on');PM.settings=cur;});
  });
}

// ============================================================
// THEME
// ============================================================
function updateBrandTitle(theme){
  var peak=document.querySelectorAll('.brand-peak');
  var momentum=document.querySelectorAll('.brand-momentum');
  var bolts=document.querySelectorAll('.header-bolt');
  var pCol='#ff906a',mCol='#ff906a',bCol='#ff906a';
  if(theme==='dark'){
    pCol='#ff906a';mCol='#ff906a';bCol='#ff906a';
  }else if(theme==='midnight'){
    pCol='#7c6aff';mCol='#ffffff';bCol='#7c6aff';
  }else if(theme==='aura'){
    pCol='#d946ef';mCol='#ffffff';bCol='#d946ef';
  }else if(theme==='light'){
    pCol='#c94f20';mCol='#1a1a1a';bCol='#c94f20';
  }
  peak.forEach(function(el){el.style.setProperty('color',pCol,'important');});
  momentum.forEach(function(el){el.style.setProperty('color',mCol,'important');});
  bolts.forEach(function(el){el.style.setProperty('color',bCol,'important');});
}
function applyTheme(theme,swId){
  document.documentElement.setAttribute('data-theme',theme);
  document.querySelectorAll('.theme-swatch').forEach(function(s){s.classList.remove('active');});
  if(swId)document.getElementById(swId).classList.add('active');
  localStorage.setItem('pm-theme',theme);
  var lbl=document.getElementById('theme-label');if(lbl)lbl.textContent=theme.charAt(0).toUpperCase()+theme.slice(1);
  updateBrandTitle(theme);
}
function openTheme(){document.getElementById('theme-sheet').classList.add('open');document.getElementById('theme-overlay').classList.add('open');}
function closeTheme(){document.getElementById('theme-sheet').classList.remove('open');document.getElementById('theme-overlay').classList.remove('open');}
(function(){var saved=localStorage.getItem('pm-theme')||'dark';var swMap={dark:'sw-dark',light:'sw-light',midnight:'sw-midnight',aura:'sw-aura'};applyTheme(saved,swMap[saved]);})();

// ============================================================
// SCROLL-HIDE NAV
// ============================================================
function initCollapsingNav() {
  var nav = document.querySelector('nav');
  if (!nav) return;

  function hide() { nav.classList.add('nav-off'); }
  function show() { nav.classList.remove('nav-off'); }

  document.querySelectorAll('.screen').forEach(function(screen) {
    var lastY = 0;
    var downTravel = 0;
    var upTravel = 0;

    screen.addEventListener('scroll', function() {
      if (!screen.classList.contains('active')) return;

      var y = screen.scrollTop;
      var delta = y - lastY;

      if (y <= 12) {
        show();
        downTravel = 0;
        upTravel = 0;
        lastY = y;
        return;
      }

      if (delta > 0) {
        downTravel += delta;
        upTravel = 0;
      } else if (delta < 0) {
        upTravel += Math.abs(delta);
        downTravel = 0;
      }

      if (downTravel > 24 && y > 72) {
        hide();
        downTravel = 0;
      }

      if (upTravel > 16) {
        show();
        upTravel = 0;
      }

      lastY = y < 0 ? 0 : y;
    }, { passive: true });
  });

  window.addEventListener('resize', show, { passive: true });
}

// ============================================================
// ===== CUSTOM ANALOG TIME PICKER — FULLY REWRITTEN =====
// ============================================================
var TP = {
  h: 7,
  m: 0,
  ap: 'AM',
  mode: 'h', // 'h' or 'm'

  open: function() {
    this.mode = 'h';
    this._kbMode = false;
    // Always start in clock mode
    var clock = document.getElementById('tp-clock-wrap');
    var kb = document.getElementById('tp-keyboard-wrap');
    var btn = document.getElementById('tp-kb-toggle');
    if (clock) clock.style.display = 'flex';
    if (kb) kb.style.display = 'none';
    if (btn) btn.textContent = '⌨';
    var overlay = document.getElementById('tp-overlay');
    overlay.classList.add('open');
    this._bindCanvas();
    this.draw();
  },

  close: function() {
    document.getElementById('tp-overlay').classList.remove('open');
  },

  cancel: function() {
    this.close();
  },

  clear: function() {
    this.h = 7; this.m = 0; this.ap = 'AM';
    var btn = document.getElementById('reminder-time-display');
    if (btn) btn.textContent = '--:-- --';
    var inp = document.getElementById('reminder-time');
    if (inp) inp.value = '';
    this.close();
  },

  confirm: function() {
    var timeStr = String(this.h).padStart(2,'0') + ':' + String(this.m).padStart(2,'0') + ' ' + this.ap;
    var btn = document.getElementById('reminder-time-display');
    if (btn) btn.textContent = timeStr;
    var inp = document.getElementById('reminder-time');
    if (inp) inp.value = String(this.h).padStart(2,'0') + ':' + String(this.m).padStart(2,'0');
    this.close();
  },

  _kbMode: false,

  keyboard: function() {
    this._kbMode = !this._kbMode;
    var clock = document.getElementById('tp-clock-wrap');
    var kb = document.getElementById('tp-keyboard-wrap');
    var btn = document.getElementById('tp-kb-toggle');
    if (this._kbMode) {
      clock.style.display = 'none';
      kb.style.display = 'block';
      var hEl = document.getElementById('tp-kb-h');
      var mEl = document.getElementById('tp-kb-m');
      if (hEl) hEl.value = this.h;
      if (mEl) mEl.value = String(this.m).padStart(2,'0');
      document.getElementById('tp-kb-ambtn').className = 'tp-ampm-btn' + (this.ap==='AM'?' active':'');
      document.getElementById('tp-kb-pmbtn').className = 'tp-ampm-btn' + (this.ap==='PM'?' active':'');
      if (btn) btn.textContent = '🕐';
      if (hEl) setTimeout(function(){hEl.focus();}, 100);
    } else {
      clock.style.display = 'flex';
      kb.style.display = 'none';
      if (btn) btn.textContent = '⌨';
      this.draw();
    }
  },

  _kbInput: function() {
    var hEl = document.getElementById('tp-kb-h');
    var mEl = document.getElementById('tp-kb-m');
    var h = parseInt(hEl ? hEl.value : '') || 0;
    var m = parseInt(mEl ? mEl.value : '') || 0;
    if (h >= 1 && h <= 12) this.h = h;
    if (m >= 0 && m <= 59) this.m = m;
    var hBtn = document.getElementById('tp-hbtn');
    var mBtn = document.getElementById('tp-mbtn');
    if (hBtn) hBtn.textContent = String(this.h).padStart(2,'0');
    if (mBtn) mBtn.textContent = String(this.m).padStart(2,'0');
  },

  setMode: function(mode) {
    this.mode = mode;
    this.draw();
  },

  setAP: function(ap) {
    this.ap = ap;
    this.draw();
  },

  draw: function() {
    // Update header time display
    var hBtn = document.getElementById('tp-hbtn');
    var mBtn = document.getElementById('tp-mbtn');
    if (hBtn) {
      hBtn.textContent = String(this.h).padStart(2, '0');
      hBtn.className = 'tp-seg ' + (this.mode === 'h' ? 'active' : 'inactive');
    }
    if (mBtn) {
      mBtn.textContent = String(this.m).padStart(2, '0');
      mBtn.className = 'tp-seg ' + (this.mode === 'm' ? 'active' : 'inactive');
    }

    // AM/PM buttons
    var amBtn = document.getElementById('tp-ambtn');
    var pmBtn = document.getElementById('tp-pmbtn');
    if (amBtn) amBtn.className = 'tp-ampm-btn ' + (this.ap === 'AM' ? 'active' : '');
    if (pmBtn) pmBtn.className = 'tp-ampm-btn ' + (this.ap === 'PM' ? 'active' : '');

    // Draw canvas clock
    this._drawCanvas();
  },

  _drawCanvas: function() {
    var cv = document.getElementById('tp-canvas');
    if (!cv) return;
    var ctx = cv.getContext('2d');
    var W = cv.width; // 280
    var cx = W / 2, cy = W / 2;
    var R = cx - 4;   // face radius
    var NR = R - 36;  // number ring radius

    // Get theme primary color
    var cs = getComputedStyle(document.documentElement);
    var primary = (cs.getPropertyValue('--primary') || '#ff906a').trim();
    var primaryDark = (cs.getPropertyValue('--primary-dark') || '#591700').trim();

    ctx.clearRect(0, 0, W, W);

    // Clock face background
    ctx.beginPath();
    ctx.arc(cx, cy, R, 0, 2 * Math.PI);
    ctx.fillStyle = '#2a2938';
    ctx.fill();

    // Numbers
    var items = this.mode === 'h'
      ? [12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
      : [0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55];

    var sel = this.mode === 'h' ? this.h : this.m;

    // Calculate selected position for the hand
    var selIdx;
    if (this.mode === 'h') {
      selIdx = (sel === 12) ? 0 : sel;
    } else {
      selIdx = sel / 5;
    }

    var handAngle = (selIdx / 12) * 2 * Math.PI - Math.PI / 2;
    var hx = cx + NR * Math.cos(handAngle);
    var hy = cy + NR * Math.sin(handAngle);

    // Draw hand line
    ctx.beginPath();
    ctx.moveTo(cx, cy);
    ctx.lineTo(hx, hy);
    ctx.strokeStyle = primary;
    ctx.lineWidth = 2;
    ctx.lineCap = 'round';
    ctx.stroke();

    // Draw numbers
    for (var i = 0; i < 12; i++) {
      var val = items[i];
      var angle = (i / 12) * 2 * Math.PI - Math.PI / 2;
      var x = cx + NR * Math.cos(angle);
      var y = cy + NR * Math.sin(angle);
      var isSel = (val === sel);

      // Highlight circle for selected
      if (isSel) {
        ctx.beginPath();
        ctx.arc(x, y, 22, 0, 2 * Math.PI);
        ctx.fillStyle = primary;
        ctx.fill();
      }

      // Number text
      var label = this.mode === 'm' ? String(val).padStart(2, '0') : String(val);
      ctx.fillStyle = isSel ? primaryDark : 'rgba(255,255,255,0.85)';
      ctx.font = (isSel ? 'bold 15px' : '14px') + ' Manrope, sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(label, x, y);
    }

    // Center dot
    ctx.beginPath();
    ctx.arc(cx, cy, 5, 0, 2 * Math.PI);
    ctx.fillStyle = primary;
    ctx.fill();
  },

  _handleTap: function(clientX, clientY) {
    var cv = document.getElementById('tp-canvas');
    if (!cv) return;
    var rect = cv.getBoundingClientRect();
    // Scale from CSS pixels to canvas pixels
    var scaleX = cv.width / rect.width;
    var scaleY = cv.height / rect.height;
    var x = (clientX - rect.left) * scaleX - cv.width / 2;
    var y = (clientY - rect.top) * scaleY - cv.height / 2;

    var angle = Math.atan2(y, x) + Math.PI / 2;
    if (angle < 0) angle += 2 * Math.PI;

    var idx = Math.round(angle / (2 * Math.PI / 12)) % 12;

    if (this.mode === 'h') {
      this.h = idx === 0 ? 12 : idx;
      // Auto-switch to minute after picking hour
      this.mode = 'm';
    } else {
      this.m = (idx * 5) % 60;
    }

    this.draw();
  },

  _bindCanvas: function() {
    if (this._bound) return;
    this._bound = true;
    var self = this;
    var cv = document.getElementById('tp-canvas');
    if (!cv) return;

    cv.addEventListener('click', function(e) {
      self._handleTap(e.clientX, e.clientY);
    });

    cv.addEventListener('touchend', function(e) {
      e.preventDefault();
      var t = e.changedTouches[0];
      self._handleTap(t.clientX, t.clientY);
    }, { passive: false });
  }
};

// Close picker when clicking overlay background (not the sheet)
document.getElementById('tp-overlay').addEventListener('click', function(e) {
  if (e.target === this) TP.cancel();
});

function logoutUser() {
  if (!confirm('Logout from PeakMomentum on this device?')) return;
  localStorage.removeItem('pm-habits');
  localStorage.removeItem('pm-settings');
  localStorage.removeItem('pm-tracking-users');
  localStorage.removeItem('pm-tracking-unlock-until');
  localStorage.removeItem('pm-theme');
  alert('Logged out');
  location.reload();
}

// ============================================================
// MOMENTUM SCORE ENGINE
// ============================================================

var MS = {

  // ── Weights (must sum to 100) ──
  W: {
    completion:  35,   // today's habit completion %
    streak:      25,   // current streak (capped at 30 days)
    consistency: 20,   // 7-day average completion
    focus:       12,   // weekly focus hours (capped at 10h)
    freeze:       8    // freeze health (tokens available + not over-used)
  },

  // ── Tier definitions ──
  TIERS: [
    { min: 90, label: 'LEGEND',    color: '#f5b2ff', bg: 'rgba(245,178,255,0.15)' },
    { min: 75, label: 'ELITE',     color: '#ff906a', bg: 'rgba(255,144,106,0.15)' },
    { min: 60, label: 'RISING',    color: '#63b3ed', bg: 'rgba(99,179,237,0.15)'  },
    { min: 40, label: 'BUILDING',  color: '#68d391', bg: 'rgba(104,211,145,0.12)' },
    { min: 0,  label: 'STARTING',  color: '#adaaaa', bg: 'rgba(173,170,170,0.1)'  }
  ],

  compute: function() {
    var habits  = PM.habits;
    var history = PM.history;
    var fz      = FZ.data;

    // ── 1. Completion score (today) ──
    var total  = habits.length || 1;
    var done   = habits.filter(function(h){ return h.done; }).length;
    var compPct = done / total;                         // 0–1
    var compScore = compPct * MS.W.completion;

    // ── 2. Streak score ──
    var stats       = getProgressStats();
    var streak      = stats.currentStreak;
    var streakScore = Math.min(streak / 30, 1) * MS.W.streak;

    // ── 3. Consistency (last 7 days avg) ──
    var today    = new Date();
    var sevenAvg = 0;
    for (var i = 1; i <= 7; i++) {
      var d   = new Date(today);
      d.setDate(today.getDate() - i);
      var key = d.toDateString();
      var ent = history[key];
      sevenAvg += ent ? ent.pct / 100 : 0;
    }
    sevenAvg /= 7;
    var consistScore = sevenAvg * MS.W.consistency;

    // ── 4. Focus score (sessions this week) ──
    var sessions  = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
    var weekStart = new Date(today);
    weekStart.setDate(today.getDate() - today.getDay());
    weekStart.setHours(0,0,0,0);
    var weekMins  = 0;
    sessions.forEach(function(s){
      if (new Date(s.timestamp) >= weekStart) weekMins += s.duration || 0;
    });
    var focusScore = Math.min(weekMins / 600, 1) * MS.W.focus; // 600 min = 10h cap

    // ── 5. Freeze health ──
    var freezeHealth = Math.min(fz.tokens / 3, 1);
    var freezeScore  = freezeHealth * MS.W.freeze;

    // ── Total ──
    var raw   = compScore + streakScore + consistScore + focusScore + freezeScore;
    var total_score = Math.round(Math.min(raw, 100));

    return {
      total:       total_score,
      factors: {
        completion:  { score: Math.round(compScore),    max: MS.W.completion,  pct: Math.round(compPct * 100),                        label: 'Today\'s Completion' },
        streak:      { score: Math.round(streakScore),  max: MS.W.streak,      pct: Math.min(Math.round(streak/30*100),100),           label: 'Streak' },
        consistency: { score: Math.round(consistScore), max: MS.W.consistency, pct: Math.round(sevenAvg * 100),                       label: '7-Day Avg' },
        focus:       { score: Math.round(focusScore),   max: MS.W.focus,       pct: Math.min(Math.round(weekMins/600*100),100),        label: 'Weekly Focus' },
        freeze:      { score: Math.round(freezeScore),  max: MS.W.freeze,      pct: Math.round(freezeHealth * 100),                   label: 'Streak Health' }
      },
      streak:   streak,
      weekMins: weekMins,
      sevenAvg: Math.round(sevenAvg * 100)
    };
  },

  getTier: function(score) {
    for (var i = 0; i < MS.TIERS.length; i++) {
      if (score >= MS.TIERS[i].min) return MS.TIERS[i];
    }
    return MS.TIERS[MS.TIERS.length - 1];
  },

  getTip: function(data) {
    var f = data.factors;
    var weakest = null;
    var weakPct = 101;
    Object.keys(f).forEach(function(k) {
      var p = f[k].pct;
      if (p < weakPct) { weakPct = p; weakest = k; }
    });
    var tips = {
      completion:  'Complete more of today\'s habits to push your score up. Even one more done adds ' + MS.W.completion + ' possible points.',
      streak:      'Consistency over time is your biggest lever. Don\'t break the chain — even partial days count.',
      consistency: 'Your 7-day average is dragging the score. Aim for at least 70% completion every day this week.',
      focus:       'Log more focus sessions this week. Every 25-min session adds to your score.',
      freeze:      'You\'re low on freeze tokens. Build your streak to 7-day milestones to earn more.'
    };
    return tips[weakest] || 'Keep building. Consistency is the only secret.';
  },

  saveHistory: function(score) {
    var key  = 'pm-score-history';
    var hist = JSON.parse(localStorage.getItem(key) || '{}');
    hist[new Date().toDateString()] = score;
    var keys = Object.keys(hist).sort(function(a,b){ return new Date(a)-new Date(b); });
    if (keys.length > 30) { delete hist[keys[0]]; }
    localStorage.setItem(key, JSON.stringify(hist));
  },

  getHistory: function() {
    return JSON.parse(localStorage.getItem('pm-score-history') || '{}');
  },

  drawRing: function(canvasId, score, animate) {
    var cv = document.getElementById(canvasId);
    if (!cv) return;
    var ctx = cv.getContext('2d');
    var W   = cv.width;
    var cx  = W / 2, cy = W / 2;
    var R   = cx - 10;
    var lw  = 12;

    var cs        = getComputedStyle(document.documentElement);
    var primary   = (cs.getPropertyValue('--primary')   || '#ff906a').trim();
    var secondary = (cs.getPropertyValue('--secondary') || '#fc7d75').trim();

    var target   = score / 100;
    var duration = animate ? 900 : 0;
    var start    = null;

    function draw(progress) {
      ctx.clearRect(0, 0, W, W);
      // Track
      ctx.beginPath();
      ctx.arc(cx, cy, R, 0, 2 * Math.PI);
      ctx.strokeStyle = 'rgba(255,255,255,0.06)';
      ctx.lineWidth   = lw;
      ctx.stroke();
      // Fill
      var end  = -Math.PI / 2 + (2 * Math.PI * progress);
      var grad = ctx.createLinearGradient(0, 0, W, W);
      grad.addColorStop(0, primary);
      grad.addColorStop(1, secondary);
      ctx.beginPath();
      ctx.arc(cx, cy, R, -Math.PI / 2, end);
      ctx.strokeStyle = grad;
      ctx.lineWidth   = lw;
      ctx.lineCap     = 'round';
      ctx.stroke();
      // Glow dot at tip
      var tipX = cx + R * Math.cos(end);
      var tipY = cy + R * Math.sin(end);
      ctx.beginPath();
      ctx.arc(tipX, tipY, lw / 2, 0, 2 * Math.PI);
      ctx.fillStyle = primary;
      ctx.fill();
    }

    if (!animate) { draw(target); return; }

    function step(ts) {
      if (!start) start = ts;
      var elapsed = ts - start;
      var t       = Math.min(elapsed / duration, 1);
      var ease    = 1 - Math.pow(1 - t, 3);
      draw(ease * target);
      if (t < 1) requestAnimationFrame(step);
    }
    requestAnimationFrame(step);
  }
};

// ── Render the score card on habits screen ──
function renderMomentumScore() {
  return; // disabled
  var container = document.getElementById('momentum-score-card');
  if (!container) return;

  var data  = MS.compute();
  var tier  = MS.getTier(data.total);
  var hist  = MS.getHistory();
  var yesterday = new Date();
  yesterday.setDate(yesterday.getDate() - 1);
  var yScore = hist[yesterday.toDateString()] || 0;
  var delta  = data.total - yScore;

  MS.saveHistory(data.total);

  var deltaHtml = delta > 0
    ? '<span class="mscore-delta up">▲ +' + delta + '</span>'
    : delta < 0
      ? '<span class="mscore-delta down">▼ ' + delta + '</span>'
      : '<span class="mscore-delta same">— same</span>';

  container.innerHTML =
    '<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:16px">'
    + '<div>'
    + '<div style="font-size:10px;font-weight:800;color:var(--text-sub);text-transform:uppercase;letter-spacing:0.1em;margin-bottom:2px">Momentum Score</div>'
    + '<div style="font-size:12px;color:var(--text-sub)">Live · updates with habits</div>'
    + '</div>'
    + deltaHtml
    + '</div>'
    + '<div style="display:flex;align-items:center;gap:20px">'
    + '<div class="mscore-ring-wrap" style="width:140px;height:140px;flex-shrink:0">'
    + '<canvas id="mscore-habits-canvas" width="140" height="140"></canvas>'
    + '<div class="mscore-ring-inner">'
    + '<div class="mscore-number mscore-animate" id="mscore-display">' + data.total + '</div>'
    + '<div class="mscore-label">/ 100</div>'
    + '</div>'
    + '</div>'
    + '<div style="flex:1">'
    + '<div class="mscore-tier-badge" style="color:' + tier.color + ';background:' + tier.bg + ';margin-bottom:12px">'
    + tier.label
    + '</div>'
    + Object.keys(data.factors).map(function(k) {
        var f = data.factors[k];
        return '<div style="margin-bottom:8px">'
          + '<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:3px">'
          + '<span style="font-size:10px;font-weight:700;color:var(--text-sub)">' + f.label + '</span>'
          + '<span style="font-size:10px;font-weight:800;color:var(--primary)">' + f.score + '/' + f.max + '</span>'
          + '</div>'
          + '<div class="mscore-factor-bar">'
          + '<div class="mscore-factor-fill" style="width:' + f.pct + '%"></div>'
          + '</div>'
          + '</div>';
      }).join('')
    + '</div>'
    + '</div>'
    + '<button onclick="openMScoreModal()" style="width:100%;margin-top:16px;padding:12px;border-radius:14px;background:rgba(255,144,106,0.1);border:1px solid rgba(255,144,106,0.2);color:var(--primary);font-weight:800;font-size:12px;cursor:pointer;letter-spacing:0.08em;text-transform:uppercase">'
    + 'VIEW FULL BREAKDOWN \u2192'
    + '</button>';

  MS.drawRing('mscore-habits-canvas', data.total, true);
}

function openMScoreModal() {
  var data = MS.compute();
  var tier = MS.getTier(data.total);

  var scoreEl = document.getElementById('mm-score');
  if (scoreEl) scoreEl.textContent = data.total;

  var badgeEl = document.getElementById('mm-tier-badge');
  if (badgeEl) {
    badgeEl.style.color      = tier.color;
    badgeEl.style.background = tier.bg;
    badgeEl.textContent      = tier.label;
  }

  var breakEl = document.getElementById('mm-breakdown');
  if (breakEl) {
    breakEl.innerHTML = Object.keys(data.factors).map(function(k) {
      var f = data.factors[k];
      return '<div class="mscore-breakdown-row">'
        + '<div>'
        + '<div style="font-size:13px;font-weight:700;color:var(--text)">' + f.label + '</div>'
        + '<div style="font-size:11px;color:var(--text-sub);margin-top:2px">' + f.pct + '% of potential</div>'
        + '</div>'
        + '<div style="display:flex;align-items:center;gap:10px">'
        + '<div class="mscore-factor-bar"><div class="mscore-factor-fill" style="width:' + f.pct + '%"></div></div>'
        + '<span style="font-size:13px;font-weight:800;color:var(--primary);min-width:36px;text-align:right">' + f.score + '/' + f.max + '</span>'
        + '</div>'
        + '</div>';
    }).join('');
  }

  var hist    = MS.getHistory();
  var days    = ['Sun','Mon','Tue','Wed','Thu','Fri','Sat'];
  var today   = new Date();
  var barData = [];
  for (var i = 6; i >= 0; i--) {
    var d = new Date(today);
    d.setDate(today.getDate() - i);
    barData.push({ label: days[d.getDay()], score: hist[d.toDateString()] || 0 });
  }

  var barsEl   = document.getElementById('mm-history-bars');
  var labelsEl = document.getElementById('mm-history-labels');
  if (barsEl) {
    barsEl.innerHTML = barData.map(function(b) {
      var h = Math.round((b.score / 100) * 64);
      return '<div class="mscore-history-bar" style="height:' + Math.max(h,4) + 'px;opacity:' + (b.score ? '1' : '0.2') + '">'
        + (b.score ? '<div class="tip">' + b.score + '</div>' : '')
        + '</div>';
    }).join('');
  }
  if (labelsEl) {
    labelsEl.innerHTML = barData.map(function(b) {
      return '<div class="mscore-day-label" style="flex:1">' + b.label + '</div>';
    }).join('');
  }

  var tipEl = document.getElementById('mm-tip');
  if (tipEl) tipEl.textContent = MS.getTip(data);

  MS.drawRing('mscore-modal-canvas', data.total, true);
  document.getElementById('mscore-modal-overlay').classList.add('open');
}

function closeMScoreModal() {
  document.getElementById('mscore-modal-overlay').classList.remove('open');
}

document.getElementById('mscore-modal-overlay').addEventListener('click', function(e) {
  if (e.target === this) closeMScoreModal();
});

// ============================================================
// STREAK FREEZE SYSTEM
// ============================================================

var FZ = {
  get data() {
    return JSON.parse(localStorage.getItem('pm-freeze') || JSON.stringify({
      tokens: 0,
      totalEarned: 0,
      totalUsed: 0,
      lastEarnedStreak: 0,
      history: []
    }));
  },
  save: function(d) {
    localStorage.setItem('pm-freeze', JSON.stringify(d));
  }
};

// Call this after computing streak to check if new tokens earned
function checkFreezeEarned(currentStreak) {
  var fz = FZ.data;
  var milestones = [7, 14, 21, 30, 45, 60, 90, 120];
  var newTokens = 0;

  milestones.forEach(function(m) {
    if (currentStreak >= m && fz.lastEarnedStreak < m) {
      newTokens++;
    }
  });

  if (newTokens > 0) {
    fz.tokens += newTokens;
    fz.totalEarned += newTokens;
    fz.lastEarnedStreak = currentStreak;
    fz.history.unshift({
      type: 'earned',
      amount: newTokens,
      streak: currentStreak,
      date: new Date().toDateString()
    });
    FZ.save(fz);
    showFreezeEarnedToast(newTokens);
  }
}

function showFreezeEarnedToast(count) {
  var toast = document.createElement('div');
  toast.style.cssText = 'position:fixed;bottom:100px;left:50%;transform:translateX(-50%);background:#63b3ed;color:#042c53;padding:12px 20px;border-radius:14px;font-weight:900;font-size:13px;z-index:9999;white-space:nowrap;box-shadow:0 8px 24px rgba(99,179,237,0.4);animation:slideUp 0.3s ease';
  toast.textContent = '\uD83E\uDDCA \xD7' + count + ' Freeze Token' + (count > 1 ? 's' : '') + ' Earned!';
  document.body.appendChild(toast);
  setTimeout(function() { toast.style.opacity = '0'; toast.style.transition = 'opacity 0.4s'; }, 2200);
  setTimeout(function() { toast.remove(); }, 2700);
}

function useFreeze() {
  var fz = FZ.data;
  if (fz.tokens <= 0) return;

  var yesterday = new Date();
  yesterday.setDate(yesterday.getDate() - 1);
  var yKey = yesterday.toDateString();

  var hist = PM.history;
  if (!hist[yKey]) {
    hist[yKey] = { done: 0, total: 1, pct: 0, frozen: true };
  } else {
    hist[yKey].frozen = true;
  }
  PM.history = hist;

  fz.tokens--;
  fz.totalUsed++;
  fz.history.unshift({
    type: 'used',
    date: yKey,
    usedOn: new Date().toDateString()
  });
  FZ.save(fz);

  updateFreezeModal();
  renderFreezeBar();

  var btn = document.getElementById('freeze-use-btn');
  if (btn) {
    btn.textContent = '\u2713 Streak Protected!';
    btn.style.background = '#22c55e';
    btn.style.color = '#052e16';
    btn.disabled = true;
    setTimeout(function() {
      btn.textContent = '\uD83E\uDDCA USE FREEZE TOKEN';
      btn.style.background = '';
      btn.style.color = '';
    }, 2000);
  }
}

function openFreezeModal() {
  updateFreezeModal();
  document.getElementById('freeze-modal-overlay').classList.add('open');
}

function closeFreezeModal() {
  document.getElementById('freeze-modal-overlay').classList.remove('open');
}

function updateFreezeModal() {
  var fz = FZ.data;
  var stats = getProgressStats();
  var streak = stats.currentStreak;

  // Check and award tokens
  checkFreezeEarned(streak);
  fz = FZ.data; // reload after potential update

  var next = getNextFreezeAt(streak);

  var subEl = document.getElementById('freeze-modal-sub');
  if (subEl) {
    if (fz.tokens === 0 && streak < 7) {
      subEl.textContent = 'Reach a 7-day streak to earn your first freeze token. ' + (7 - streak) + ' days to go!';
    } else if (fz.tokens === 0) {
      subEl.textContent = next
        ? 'Next token at a ' + next + '-day streak. Keep going!'
        : 'All milestone tokens earned. Keep your streak strong!';
    } else {
      subEl.textContent = 'You have ' + fz.tokens + ' freeze token' + (fz.tokens !== 1 ? 's' : '') + '. Use one to protect yesterday\'s streak.';
    }
  }

  var els = {
    'fm-tokens': fz.tokens,
    'fm-streak': streak,
    'fm-earned': fz.totalEarned,
    'fm-used': fz.totalUsed
  };
  Object.keys(els).forEach(function(id) {
    var el = document.getElementById(id);
    if (el) el.textContent = els[id];
  });

  var useBtn = document.getElementById('freeze-use-btn');
  if (useBtn) {
    useBtn.disabled = fz.tokens <= 0;
    useBtn.textContent = fz.tokens > 0
      ? '\uD83E\uDDCA USE FREEZE TOKEN (' + fz.tokens + ' left)'
      : '\uD83E\uDDCA NO TOKENS LEFT';
  }

  var histEl = document.getElementById('fm-history');
  if (histEl) {
    if (!fz.history.length) {
      histEl.innerHTML = '<div style="text-align:center;padding:16px;color:var(--text-sub);font-size:13px">No activity yet</div>';
    } else {
      histEl.innerHTML = fz.history.slice(0, 6).map(function(item) {
        var tag = item.type === 'earned'
          ? '<span class="freeze-earned-tag">+' + item.amount + ' EARNED</span>'
          : '<span class="freeze-used-tag">USED</span>';
        var desc = item.type === 'earned'
          ? 'Reached ' + item.streak + '-day streak'
          : 'Protected ' + item.date;
        return '<div class="freeze-history-row">'
          + '<div>'
          + '<div style="font-size:13px;font-weight:700;color:var(--text)">' + (item.usedOn || item.date) + '</div>'
          + '<div style="font-size:11px;color:var(--text-sub);margin-top:2px">' + desc + '</div>'
          + '</div>'
          + tag
          + '</div>';
      }).join('');
    }
  }
}

function getNextFreezeAt(streak) {
  var milestones = [7, 14, 21, 30, 45, 60, 90, 120];
  for (var i = 0; i < milestones.length; i++) {
    if (milestones[i] > streak) return milestones[i];
  }
  return null;
}

function renderFreezeBar() {
  var container = document.getElementById('freeze-bar-container');
  if (!container) return;

  var fz = FZ.data;
  var stats = getProgressStats();
  var streak = stats.currentStreak;
  var next = getNextFreezeAt(streak);

  var tokenDots = '';
  if (fz.totalEarned > 0) {
    for (var i = 0; i < Math.max(3, fz.totalEarned); i++) {
      var cls = i < fz.tokens ? 'freeze-token earned' : 'freeze-token used';
      tokenDots += '<div class="' + cls + '">\uD83E\uDDCA</div>';
    }
  } else {
    for (var j = 0; j < 3; j++) {
      tokenDots += '<div class="freeze-token used">\uD83E\uDDCA</div>';
    }
  }

  container.innerHTML =
    '<div class="freeze-bar" onclick="openFreezeModal()">'
    + '<div class="freeze-bar-left">'
    + '<div class="freeze-bar-icon">\uD83E\uDDCA</div>'
    + '<div>'
    + '<div class="freeze-bar-label">Streak Freeze</div>'
    + '<div class="freeze-bar-sub">'
    + (fz.tokens > 0
      ? fz.tokens + ' token' + (fz.tokens !== 1 ? 's' : '') + ' ready \xB7 tap to use'
      : next
        ? (next - streak) + ' days to next token'
        : 'Keep your streak going!')
    + '</div>'
    + '</div>'
    + '</div>'
    + '<div class="freeze-tokens-row">' + tokenDots + '</div>'
    + '</div>';
}

document.getElementById('freeze-modal-overlay').addEventListener('click', function(e) {
  if (e.target === this) closeFreezeModal();
});

// ============================================================
// DAILY CHECK-IN SYSTEM
// ============================================================

var CI = {
  step:       0,
  totalSteps: 5,
  mood:       null,
  intention:  '',
  GEMINI_KEY: localStorage.getItem('pm-gemini-key') || 'YOUR_GEMINI_API_KEY', // ← paste your key here

  btnLabels: [
    "LET'S SEE TODAY \u2192",
    'NEXT \u2192',
    'SET MY INTENTION \u2192',
    'GET MY BRIEF \u2192',
    "LET'S GO \uD83D\uDD25"
  ],

  shouldShow: function() {
    var lastShown = localStorage.getItem('pm-checkin-date');
    var today     = new Date().toDateString();
    if (lastShown === today) return false;
    var h = new Date().getHours();
    return h >= 4 && h < 11;
  },

  markShown: function() {
    localStorage.setItem('pm-checkin-date', new Date().toDateString());
  },

  open: function() {
    this.step      = 0;
    this.mood      = null;
    this.intention = '';
    this._populate();
    this._syncStep();
    document.getElementById('checkin-overlay').classList.add('open');
    this.markShown();
  },

  forceOpen: function() {
    this.step      = 0;
    this.mood      = null;
    this.intention = '';
    this._populate();
    this._syncStep();
    document.getElementById('checkin-overlay').classList.add('open');
  },

  close: function() {
    document.getElementById('checkin-overlay').classList.remove('open');
    if (this.intention) {
      var saved = JSON.parse(localStorage.getItem('pm-intentions') || '{}');
      saved[new Date().toDateString()] = { text: this.intention, mood: this.mood };
      localStorage.setItem('pm-intentions', JSON.stringify(saved));
    }
    renderHabits();
  },

  _populate: function() {
    var h = new Date().getHours();
    var greetings = [
      { emoji: '\uD83C\uDF19', title: 'Up Early?',     sub: 'The world is quiet. Perfect for momentum.' },
      { emoji: '\uD83C\uDF05', title: 'Good Morning',  sub: 'Here\'s how yesterday went and what\'s ahead.' },
      { emoji: '\u2600\uFE0F', title: 'Rise & Shine',  sub: 'A new day, a fresh slate. Let\'s build.' },
      { emoji: '\uD83C\uDF24\uFE0F', title: 'Morning Check', sub: 'Quick brief before you dive in.' }
    ];
    var g = h < 6 ? greetings[0] : h < 9 ? greetings[1] : h < 11 ? greetings[2] : greetings[3];

    var emojiEl = document.getElementById('ci-greeting-emoji');
    var titleEl = document.getElementById('ci-greeting-title');
    var subEl   = document.getElementById('ci-greeting-sub');
    if (emojiEl) emojiEl.textContent = g.emoji;
    if (titleEl) titleEl.textContent = g.title;
    if (subEl)   subEl.textContent   = g.sub;

    var stats     = getProgressStats();
    var hist      = PM.history;
    var yesterday = new Date();
    yesterday.setDate(yesterday.getDate() - 1);
    var yData     = hist[yesterday.toDateString()];
    var yPct      = yData ? yData.pct : 0;
    var score     = (typeof MS !== 'undefined') ? MS.compute().total : 0;

    var streakEl = document.getElementById('ci-stat-streak');
    var yestEl   = document.getElementById('ci-stat-yesterday');
    var scoreEl  = document.getElementById('ci-stat-score');
    if (streakEl) streakEl.textContent = stats.currentStreak;
    if (yestEl)   yestEl.textContent   = yPct + '%';
    if (scoreEl)  scoreEl.textContent  = score;

    var listEl = document.getElementById('ci-habit-list');
    if (listEl) {
      var habits = PM.habits.slice(0, 4);
      listEl.innerHTML = habits.map(function(h) {
        return '<div class="checkin-habit-row">'
          + '<div class="checkin-habit-emoji">' + escapeHtml(h.emoji) + '</div>'
          + '<div>'
          + '<div class="checkin-habit-name">' + escapeHtml(h.name) + '</div>'
          + '<div class="checkin-habit-goal">' + escapeHtml(h.goal) + '</div>'
          + '</div>'
          + '</div>';
      }).join('');
      if (PM.habits.length > 4) {
        listEl.innerHTML += '<div style="text-align:center;font-size:12px;color:var(--text-sub);padding:8px;font-weight:700">+ ' + (PM.habits.length - 4) + ' more habits</div>';
      }
    }

    var intentEl = document.getElementById('ci-intention');
    if (intentEl) {
      intentEl.value = '';
      intentEl.addEventListener('input', function() {
        CI.intention = this.value;
        var cc = document.getElementById('ci-char-count');
        if (cc) cc.textContent = this.value.length;
      });
    }
  },

  _syncStep: function() {
    var total = this.totalSteps;
    for (var i = 0; i < total; i++) {
      var el = document.getElementById('ci-step-' + i);
      if (el) el.classList.toggle('active', i === this.step);
    }
    var progEl = document.getElementById('ci-progress');
    if (progEl) progEl.style.width = ((this.step + 1) / total * 100) + '%';
    var dots = document.querySelectorAll('.checkin-dot');
    dots.forEach(function(d, i) {
      d.classList.remove('active', 'done');
      if (i === CI.step)     d.classList.add('active');
      else if (i < CI.step)  d.classList.add('done');
    });
    var btn = document.getElementById('ci-next-btn');
    if (btn) btn.textContent = CI.btnLabels[CI.step] || 'NEXT \u2192';
    if (this.step === 4) this._fetchAI();
  },

  _fetchAI: async function() {
    var textEl = document.getElementById('ci-ai-text');
    if (!textEl) return;
    textEl.className = 'checkin-ai-text loading';
    textEl.textContent = 'Generating your brief...';

    var stats      = getProgressStats();
    var habits     = PM.habits;
    var habitNames = habits.map(function(h){ return h.name; }).join(', ');
    var moodStr    = CI.mood || 'not specified';
    var intentStr  = CI.intention || 'not set';
    var y = new Date(); y.setDate(y.getDate() - 1);
    var yD = PM.history[y.toDateString()];
    var yPctStr = yD ? yD.pct + '%' : '0%';

    var prompt = 'You are a personal momentum coach inside a habit app. '
      + 'Give a SHORT (2-3 sentence max), energetic, personalized morning brief. '
      + 'User context: streak=' + stats.currentStreak + ' days, '
      + 'yesterday completion=' + yPctStr + ', '
      + 'mood today=' + moodStr + ', '
      + 'intention="' + intentStr + '", '
      + 'habits today: ' + habitNames + '. '
      + 'Be direct, motivating, specific to their data. No generic fluff. No emojis.';

    try {
      var res = await fetch(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=' + CI.GEMINI_KEY,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            contents: [{ parts: [{ text: prompt }] }],
            generationConfig: { maxOutputTokens: 120, temperature: 0.8 }
          })
        }
      );
      var data = await res.json();
      var text = (data.candidates && data.candidates[0] && data.candidates[0].content &&
                  data.candidates[0].content.parts && data.candidates[0].content.parts[0] &&
                  data.candidates[0].content.parts[0].text)
                  || 'Stay consistent. Every habit done today compounds into who you become.';
      textEl.className = 'checkin-ai-text';
      textEl.textContent = text.trim();
    } catch(e) {
      textEl.className = 'checkin-ai-text';
      textEl.textContent = 'Stay consistent. Every rep, every session, every habit done today compounds into the person you\'re becoming. Make today count.';
    }
  }
};

function selectMood(btn) {
  document.querySelectorAll('.checkin-mood-btn').forEach(function(b) {
    b.classList.remove('selected');
  });
  btn.classList.add('selected');
  CI.mood = btn.getAttribute('data-mood');
  setTimeout(function() { ciNext(); }, 500);
}

function ciNext() {
  if (CI.step === 1 && !CI.mood) {
    var row = document.getElementById('ci-mood-row');
    if (row) {
      row.style.transition = 'transform 0.1s';
      row.style.transform = 'translateX(-8px)';
      setTimeout(function(){ row.style.transform = 'translateX(8px)'; }, 100);
      setTimeout(function(){ row.style.transform = ''; }, 200);
    }
    return;
  }
  if (CI.step >= CI.totalSteps - 1) { CI.close(); return; }
  CI.step++;
  CI._syncStep();
}

function ciSkip() {
  CI.close();
}

function maybeShowCheckin() {
  if (CI.shouldShow()) {
    setTimeout(function() { CI.open(); }, 800);
  }
}

// ============================================================
// WEEKLY REVIEW SYSTEM
// ============================================================

var WR = {
  GEMINI_KEY: localStorage.getItem('pm-gemini-key') || 'YOUR_GEMINI_API_KEY', // ← same key as check-in

  // Get Mon–Sun of a given week offset (0 = this week, -1 = last)
  getWeekDays: function(offset) {
    offset = offset || 0;
    var today = new Date();
    var day   = today.getDay();
    var monday = new Date(today);
    monday.setDate(today.getDate() - ((day + 6) % 7) + (offset * 7));
    monday.setHours(0, 0, 0, 0);
    var days = [];
    for (var i = 0; i < 7; i++) {
      var d = new Date(monday);
      d.setDate(monday.getDate() + i);
      days.push(d);
    }
    return days;
  },

  // Get completion % for a single day from history
  getDayPct: function(dateObj) {
    var key = dateObj.toDateString();
    var today = new Date().toDateString();
    if (key === today) {
      var habits = PM.habits;
      var total  = habits.length;
      if (!total) return 0;
      var done = habits.filter(function(h){ return h.done; }).length;
      return Math.round(done / total * 100);
    }
    var entry = PM.history[key];
    return entry ? entry.pct : 0;
  },

  // Get focus minutes for a week
  getWeekFocusMins: function(days) {
    var sessions = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
    var start    = days[0].getTime();
    var end      = days[6].getTime() + 86400000;
    var mins     = 0;
    sessions.forEach(function(s) {
      var t = s.timestamp || 0;
      if (t >= start && t < end) mins += s.duration || 0;
    });
    return mins;
  },

  // Get per-habit completion rate across a week
  getHabitWeekRates: function(days) {
    var habits  = PM.habits;
    var history = PM.history;
    var rates   = {};

    habits.forEach(function(h) {
      var doneCount = 0;
      var totalDays = 0;
      days.forEach(function(d) {
        var key = d.toDateString();
        if (key === new Date().toDateString()) {
          totalDays++;
          if (h.done) doneCount++;
        } else {
          var entry = history[key];
          if (entry) {
            totalDays++;
            if (entry.pct === 100) doneCount++;
          }
        }
      });
      rates[h.id] = totalDays ? Math.round(doneCount / totalDays * 100) : 0;
    });
    return rates;
  },

  // Get moods from check-in data for a week
  getWeekMoods: function(days) {
    var intentions = JSON.parse(localStorage.getItem('pm-intentions') || '{}');
    return days.map(function(d) {
      var entry = intentions[d.toDateString()];
      return entry ? entry.mood : null;
    });
  },

  moodEmoji: {
    amazing:    '🔥',
    good:       '😊',
    okay:       '😐',
    tired:      '😴',
    struggling: '😤'
  },

  shouldShow: function() {
    var last   = localStorage.getItem('pm-wr-last-shown');
    var sunday = new Date();
    var day    = sunday.getDay();
    if (day !== 0) return false; // only on Sunday
    var thisSunday = new Date(sunday);
    thisSunday.setHours(0,0,0,0);
    return last !== thisSunday.toDateString();
  },

  markShown: function() {
    var sunday = new Date();
    sunday.setHours(0,0,0,0);
    localStorage.setItem('pm-wr-last-shown', sunday.toDateString());
  },

  open: function() {
    this.markShown();
    this._populate();
    var overlay = document.getElementById('wr-overlay');
    if (overlay) overlay.classList.add('open');
    var scroll = document.getElementById('wr-scroll');
    if (scroll) scroll.scrollTop = 0;
  },

  _populate: function() {
    var thisWeek = this.getWeekDays(0);
    var lastWeek = this.getWeekDays(-1);
    var days     = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];

    // Date range
    var drEl = document.getElementById('wr-date-range');
    if (drEl) {
      var fmt = function(d) {
        return d.toLocaleDateString('en-US', { month:'short', day:'numeric' });
      };
      drEl.textContent = fmt(thisWeek[0]) + ' – ' + fmt(thisWeek[6]);
    }

    // This week pcts
    var thisPcts = thisWeek.map(function(d){ return WR.getDayPct(d); });
    var lastPcts = lastWeek.map(function(d){ return WR.getDayPct(d); });

    var thisAvg = Math.round(thisPcts.reduce(function(a,b){ return a+b; }, 0) / 7);
    var lastAvg = Math.round(lastPcts.reduce(function(a,b){ return a+b; }, 0) / 7);
    var perfectDays = thisPcts.filter(function(p){ return p === 100; }).length;
    var focusMins   = this.getWeekFocusMins(thisWeek);
    var stats       = getProgressStats();

    // Stats grid
    this._setText('wr-avg-completion', thisAvg + '%');
    this._setText('wr-perfect-days',   perfectDays);
    this._setText('wr-focus-hours',    (focusMins / 60).toFixed(1) + 'h');
    this._setText('wr-streak',         stats.currentStreak);
    this._setText('wr-this-avg',       thisAvg + '%');
    this._setText('wr-last-avg',       lastAvg + '%');

    // Delta pill
    var delta   = thisAvg - lastAvg;
    var pillEl  = document.getElementById('wr-delta-pill');
    if (pillEl) {
      if (delta > 0) {
        pillEl.className    = 'wr-delta-pill up';
        pillEl.textContent  = '▲ +' + delta + '% better than last week';
      } else if (delta < 0) {
        pillEl.className    = 'wr-delta-pill down';
        pillEl.textContent  = '▼ ' + delta + '% vs last week';
      } else {
        pillEl.className    = 'wr-delta-pill same';
        pillEl.textContent  = '— Same as last week';
      }
    }

    // Day bars
    var barsEl   = document.getElementById('wr-day-bars');
    var labelsEl = document.getElementById('wr-day-labels');
    if (barsEl) {
      var maxPct = Math.max.apply(null, thisPcts.concat(lastPcts)) || 1;
      barsEl.innerHTML = thisPcts.map(function(pct, i) {
        var h      = Math.round(pct / 100 * 72);
        var isToday = thisWeek[i].toDateString() === new Date().toDateString();
        return '<div class="wr-day-bar-wrap">'
          + '<div class="wr-day-bar' + (isToday ? ' today' : '') + '" style="height:' + Math.max(h,4) + 'px;opacity:' + (pct ? '1' : '0.2') + '">'
          + '</div>'
          + '</div>';
      }).join('');
    }
    if (labelsEl) {
      labelsEl.innerHTML = days.map(function(d, i) {
        var isToday = thisWeek[i].toDateString() === new Date().toDateString();
        return '<div style="flex:1;text-align:center;font-size:9px;font-weight:800;color:' + (isToday ? 'var(--primary)' : 'var(--text-sub)') + ';text-transform:uppercase;letter-spacing:0.04em;margin-top:4px">' + d + '</div>';
      }).join('');
    }

    // Habit breakdown
    var rates     = this.getHabitWeekRates(thisWeek);
    var habits    = PM.habits;
    var breakEl   = document.getElementById('wr-habit-breakdown');
    if (breakEl) {
      if (!habits.length) {
        breakEl.innerHTML = '<div style="text-align:center;padding:16px;color:var(--text-sub);font-size:13px">No habits tracked yet</div>';
      } else {
        var sorted = habits.slice().sort(function(a, b) {
          return (rates[b.id] || 0) - (rates[a.id] || 0);
        });
        breakEl.innerHTML = sorted.map(function(h) {
          var pct = rates[h.id] || 0;
          return '<div class="wr-habit-row">'
            + '<div class="wr-habit-emoji">' + escapeHtml(h.emoji) + '</div>'
            + '<div class="wr-habit-info">'
            + '<div class="wr-habit-name">' + escapeHtml(h.name) + '</div>'
            + '<div class="wr-habit-bar-wrap"><div class="wr-habit-bar-fill" style="width:' + pct + '%"></div></div>'
            + '</div>'
            + '<div class="wr-habit-pct">' + pct + '%</div>'
            + '</div>';
        }).join('');
      }
    }

    // Mood chart
    var moods     = this.getWeekMoods(thisWeek);
    var moodEl    = document.getElementById('wr-mood-chart');
    var moodLblEl = document.getElementById('wr-mood-labels');
    if (moodEl) {
      moodEl.innerHTML = moods.map(function(m) {
        return '<div class="wr-mood-dot">'
          + '<div class="wr-mood-circle' + (m ? ' has-data' : '') + '">'
          + (m ? WR.moodEmoji[m] || '😐' : '')
          + '</div>'
          + '</div>';
      }).join('');
    }
    if (moodLblEl) {
      moodLblEl.innerHTML = days.map(function(d) {
        return '<div style="flex:1;text-align:center;font-size:9px;font-weight:800;color:var(--text-sub);text-transform:uppercase">' + d + '</div>';
      }).join('');
    }

    // Wins
    this._buildWins(thisAvg, perfectDays, focusMins, stats, rates, habits);

    // Next week focus
    this._buildNextWeek(thisAvg, rates, habits, delta);

    // AI Summary
    this._fetchAI(thisAvg, lastAvg, delta, perfectDays, focusMins, stats, rates, habits, moods);
  },

  _buildWins: function(avg, perfect, focusMins, stats, rates, habits) {
    var winsEl = document.getElementById('wr-wins');
    if (!winsEl) return;

    var wins = [];

    if (perfect >= 5)
      wins.push({ icon:'🏆', title:'Near-Perfect Week', sub: perfect + ' out of 7 days completed at 100%' });
    else if (perfect >= 3)
      wins.push({ icon:'🎯', title: perfect + ' Perfect Days', sub:'Consistency is your superpower' });

    if (stats.currentStreak >= 7)
      wins.push({ icon:'🔥', title: stats.currentStreak + '-Day Streak', sub:'You haven\'t missed a day in ' + stats.currentStreak + ' days' });

    if (focusMins >= 300)
      wins.push({ icon:'⚡', title: Math.round(focusMins / 60) + ' Hours of Deep Focus', sub:'Elite-level concentration this week' });

    var bestHabit = null;
    var bestRate  = 0;
    habits.forEach(function(h) {
      if ((rates[h.id] || 0) > bestRate) {
        bestRate  = rates[h.id];
        bestHabit = h;
      }
    });
    if (bestHabit && bestRate >= 80)
      wins.push({ icon: bestHabit.emoji, title: bestHabit.name, sub: bestRate + '% completion — your most consistent habit this week' });

    if (avg >= 70)
      wins.push({ icon:'📈', title: avg + '% Weekly Average', sub:'Above the 70% momentum threshold' });

    if (!wins.length)
      wins.push({ icon:'🌱', title:'You Showed Up', sub:'Every week you build is a step forward. Keep going.' });

    winsEl.innerHTML = wins.map(function(w) {
      return '<div class="wr-win-card">'
        + '<div class="wr-win-icon">' + w.icon + '</div>'
        + '<div><div class="wr-win-title">' + w.title + '</div><div class="wr-win-sub">' + w.sub + '</div></div>'
        + '</div>';
    }).join('');
  },

  _buildNextWeek: function(avg, rates, habits, delta) {
    var el = document.getElementById('wr-next-week');
    if (!el) return;

    var items = [];

    // Find weakest habit
    var weakest = null;
    var weakRate = 101;
    habits.forEach(function(h) {
      var r = rates[h.id] || 0;
      if (r < weakRate) { weakRate = r; weakest = h; }
    });

    if (weakest && weakRate < 60)
      items.push('Focus extra on <strong>' + weakest.emoji + ' ' + weakest.name + '</strong> — only ' + weakRate + '% this week');

    if (delta < 0)
      items.push('Last week was stronger. Aim for ' + Math.min(avg + 10, 100) + '% average to bounce back');

    if (avg >= 80)
      items.push('Maintain the momentum — don\'t let a great week make you complacent');

    items.push('Log one note per habit to build your journal and track patterns');
    items.push('Aim for at least ' + Math.max(3, Math.round(avg / 20)) + ' focus sessions this week');

    el.innerHTML = items.slice(0, 4).map(function(text, i) {
      return '<div class="wr-next-week-item">'
        + '<div class="wr-next-week-num">' + (i + 1) + '</div>'
        + '<div class="wr-next-week-text">' + text + '</div>'
        + '</div>';
    }).join('');
  },

  _fetchAI: async function(avg, lastAvg, delta, perfect, focusMins, stats, rates, habits, moods) {
    var textEl = document.getElementById('wr-ai-text');
    if (!textEl) return;
    textEl.className = 'wr-ai-text loading';
    textEl.textContent = 'Analysing your week...';

    var habitSummary = habits.map(function(h) {
      return h.name + ' (' + (rates[h.id] || 0) + '%)';
    }).join(', ');

    var moodSummary = moods.filter(Boolean).join(', ') || 'not tracked';

    var prompt = 'You are a personal performance coach. Write a SHORT (3–4 sentences max) '
      + 'weekly review summary. Be direct, data-driven, encouraging but honest. '
      + 'Data: avg completion=' + avg + '%, last week=' + lastAvg + '%, '
      + 'delta=' + (delta >= 0 ? '+' : '') + delta + '%, '
      + 'perfect days=' + perfect + '/7, '
      + 'focus time=' + Math.round(focusMins / 60 * 10) / 10 + 'h, '
      + 'streak=' + stats.currentStreak + ' days, '
      + 'habits: ' + habitSummary + ', '
      + 'moods this week: ' + moodSummary + '. '
      + 'No bullet points. No emojis. Speak directly to the person. '
      + 'End with one specific action for next week.';

    try {
      var res = await fetch(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=' + this.GEMINI_KEY,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            contents: [{ parts: [{ text: prompt }] }],
            generationConfig: { maxOutputTokens: 160, temperature: 0.75 }
          })
        }
      );
      var data = await res.json();
      var text = data.candidates?.[0]?.content?.parts?.[0]?.text
        || 'Solid week. The data shows you\'re building real consistency. Keep the streak alive and target your weakest habit first each morning next week.';
      textEl.className = 'wr-ai-text';
      textEl.textContent = text.trim();
    } catch(e) {
      textEl.className = 'wr-ai-text';
      textEl.textContent = 'Consistency compounds. Every week you show up, you\'re building the version of yourself you\'re working toward. Next week, hit your weakest habit first.';
    }
  },

  _setText: function(id, val) {
    var el = document.getElementById(id);
    if (el) el.textContent = val;
  }
};

function closeWeeklyReview() {
  var overlay = document.getElementById('wr-overlay');
  if (overlay) overlay.classList.remove('open');
}

function maybeShowWeeklyReview() {
  if (WR.shouldShow()) {
    setTimeout(function() { WR.open(); }, 1200);
  }
}

// ============================================================
// HABIT TEMPLATES SYSTEM
// ============================================================

var TPL = {
  selectedIds: [],
  currentPack: 0,

  packs: [
    {
      id:    'morning',
      name:  'Morning Warrior',
      icon:  '🌅',
      color: 'rgba(255,144,106,0.15)',
      desc:  'Build an unstoppable morning routine. Done before 9am, the rest of the day is yours.',
      habits: [
        { id:'m1', emoji:'💧', name:'Drink 500ml Water',       goal:'500ml on waking',     category:'Wellness',     unit:'ML',  target:500,  color:'text-tertiary' },
        { id:'m2', emoji:'🏃', name:'Morning Run',             goal:'3 km minimum',        category:'Fitness',      unit:'KM',  target:3,    color:'text-primary'  },
        { id:'m3', emoji:'🧘', name:'Morning Meditation',      goal:'10 mins mindfulness', category:'Mindfulness',  unit:'MIN', target:10,   color:'text-tertiary' },
        { id:'m4', emoji:'📓', name:'Gratitude Journal',       goal:'3 things written',    category:'Mindset',      unit:'DONE',target:1,    color:'text-secondary'},
        { id:'m5', emoji:'🚫', name:'No Phone First Hour',     goal:'60 min phone-free',   category:'Mindset',      unit:'MIN', target:60,   color:'text-secondary'},
        { id:'m6', emoji:'🥗', name:'Healthy Breakfast',       goal:'No junk food',        category:'Wellness',     unit:'DONE',target:1,    color:'text-tertiary' },
        { id:'m7', emoji:'☀️', name:'Sunlight Exposure',       goal:'10 mins outside',     category:'Wellness',     unit:'MIN', target:10,   color:'text-tertiary' }
      ]
    },
    {
      id:    'deepwork',
      name:  'Deep Work',
      icon:  '⚡',
      color: 'rgba(245,178,255,0.12)',
      desc:  'Cal Newport-inspired habits for elite cognitive performance and distraction-free output.',
      habits: [
        { id:'d1', emoji:'🔥', name:'Deep Work Session',       goal:'90 mins focused',     category:'Productivity', unit:'MIN', target:90,   color:'text-primary'  },
        { id:'d2', emoji:'📵', name:'No Social Media',         goal:'Zero opens today',    category:'Mindset',      unit:'DONE',target:1,    color:'text-secondary'},
        { id:'d3', emoji:'📋', name:'Daily Shutdown Ritual',   goal:'Clear inbox + plan',  category:'Productivity', unit:'DONE',target:1,    color:'text-primary'  },
        { id:'d4', emoji:'📖', name:'Read Non-Fiction',        goal:'30 pages minimum',    category:'Mindset',      unit:'PGS', target:30,   color:'text-secondary'},
        { id:'d5', emoji:'✍️', name:'Write 500 Words',         goal:'500 words output',    category:'Productivity', unit:'WORDS',target:500, color:'text-primary'  },
        { id:'d6', emoji:'🎯', name:'Single Priority Task',    goal:'One critical task done',category:'Productivity',unit:'DONE',target:1,   color:'text-primary'  },
        { id:'d7', emoji:'🚫', name:'No Meetings Before Noon', goal:'AM protected',        category:'Productivity', unit:'DONE',target:1,    color:'text-primary'  }
      ]
    },
    {
      id:    'fitness',
      name:  'Fitness Pack',
      icon:  '💪',
      color: 'rgba(104,211,145,0.1)',
      desc:  'Progressive habits that build real physical strength, endurance, and recovery.',
      habits: [
        { id:'f1', emoji:'🏋️', name:'Strength Training',      goal:'45 mins lifting',     category:'Fitness',      unit:'MIN', target:45,   color:'text-primary'  },
        { id:'f2', emoji:'🏃', name:'Cardio Session',          goal:'30 mins minimum',     category:'Fitness',      unit:'MIN', target:30,   color:'text-primary'  },
        { id:'f3', emoji:'💧', name:'Hydrate 3L',              goal:'3 litres water',      category:'Wellness',     unit:'L',   target:3,    color:'text-tertiary' },
        { id:'f4', emoji:'🥩', name:'Hit Protein Goal',        goal:'150g protein',        category:'Wellness',     unit:'G',   target:150,  color:'text-tertiary' },
        { id:'f5', emoji:'😴', name:'8 Hours Sleep',           goal:'In bed by 10:30pm',   category:'Wellness',     unit:'HRS', target:8,    color:'text-tertiary' },
        { id:'f6', emoji:'🧘', name:'Mobility / Stretch',      goal:'15 mins daily',       category:'Fitness',      unit:'MIN', target:15,   color:'text-primary'  },
        { id:'f7', emoji:'📊', name:'Log Workouts',            goal:'Track sets + reps',   category:'Fitness',      unit:'DONE',target:1,    color:'text-primary'  }
      ]
    },
    {
      id:    'mental',
      name:  'Mental Health',
      icon:  '🧠',
      color: 'rgba(99,179,237,0.1)',
      desc:  'Science-backed habits for emotional regulation, stress reduction, and clarity of mind.',
      habits: [
        { id:'mh1', emoji:'🧘', name:'Mindfulness Meditation', goal:'15 mins daily',       category:'Mindfulness',  unit:'MIN', target:15,   color:'text-tertiary' },
        { id:'mh2', emoji:'📓', name:'Journaling',             goal:'Write for 10 mins',   category:'Mindset',      unit:'MIN', target:10,   color:'text-secondary'},
        { id:'mh3', emoji:'🚶', name:'Evening Walk',           goal:'20 min walk outside', category:'Wellness',     unit:'MIN', target:20,   color:'text-tertiary' },
        { id:'mh4', emoji:'📵', name:'Digital Sunset',         goal:'No screens after 9pm',category:'Mindset',      unit:'DONE',target:1,    color:'text-secondary'},
        { id:'mh5', emoji:'🫁', name:'Box Breathing',          goal:'5 mins breathwork',   category:'Mindfulness',  unit:'MIN', target:5,    color:'text-tertiary' },
        { id:'mh6', emoji:'🤝', name:'Connect with Someone',   goal:'Real conversation',   category:'Mindset',      unit:'DONE',target:1,    color:'text-secondary'},
        { id:'mh7', emoji:'🎨', name:'Creative Time',          goal:'30 mins hobby',       category:'Mindfulness',  unit:'MIN', target:30,   color:'text-tertiary' }
      ]
    },
    {
      id:    'finance',
      name:  'Finance & Growth',
      icon:  '💰',
      color: 'rgba(250,199,117,0.1)',
      desc:  'Build the daily disciplines of financially free people. Small habits, massive compounding.',
      habits: [
        { id:'fi1', emoji:'📊', name:'Track Daily Spending',   goal:'Log every expense',   category:'Productivity', unit:'DONE',target:1,    color:'text-primary'  },
        { id:'fi2', emoji:'📈', name:'Review Investments',     goal:'Check portfolio',     category:'Productivity', unit:'DONE',target:1,    color:'text-primary'  },
        { id:'fi3', emoji:'📚', name:'Learn Something New',    goal:'30 mins learning',    category:'Mindset',      unit:'MIN', target:30,   color:'text-secondary'},
        { id:'fi4', emoji:'✉️', name:'Reach Out Professionally',goal:'1 valuable message', category:'Productivity', unit:'DONE',target:1,    color:'text-primary'  },
        { id:'fi5', emoji:'🚫', name:'No Impulse Purchases',   goal:'Stick to the plan',   category:'Mindset',      unit:'DONE',target:1,    color:'text-secondary'},
        { id:'fi6', emoji:'💡', name:'Work on Side Project',   goal:'45 mins building',    category:'Productivity', unit:'MIN', target:45,   color:'text-primary'  }
      ]
    },
    {
      id:    'student',
      name:  'Student Mode',
      icon:  '🎓',
      color: 'rgba(104,211,145,0.08)',
      desc:  'Academic excellence meets personal discipline. Built for exam season and beyond.',
      habits: [
        { id:'st1', emoji:'📚', name:'Study Session',          goal:'2 hours focused study',category:'Productivity',unit:'HRS', target:2,    color:'text-primary'  },
        { id:'st2', emoji:'✏️', name:'Review Yesterday\'s Notes',goal:'20 mins spaced recall',category:'Mindset',   unit:'MIN', target:20,   color:'text-secondary'},
        { id:'st3', emoji:'🧠', name:'Practice Problems',      goal:'10 questions minimum',category:'Productivity', unit:'QNS', target:10,   color:'text-primary'  },
        { id:'st4', emoji:'💧', name:'Stay Hydrated',          goal:'2L water minimum',    category:'Wellness',     unit:'L',   target:2,    color:'text-tertiary' },
        { id:'st5', emoji:'🚶', name:'Movement Break',         goal:'10 min walk between sessions',category:'Fitness',unit:'MIN',target:10,  color:'text-primary'  },
        { id:'st6', emoji:'😴', name:'Sleep by Midnight',      goal:'In bed before 12am',  category:'Wellness',     unit:'DONE',target:1,    color:'text-tertiary' },
        { id:'st7', emoji:'📵', name:'Phone-Free Study',       goal:'No phone during study',category:'Mindset',     unit:'DONE',target:1,    color:'text-secondary'}
      ]
    }
  ],

  open: function() {
    this.selectedIds  = [];
    this.currentPack  = 0;
    this._renderTabs();
    this._renderPack(0);
    document.getElementById('tpl-modal-overlay').classList.add('open');
  },

  close: function() {
    document.getElementById('tpl-modal-overlay').classList.remove('open');
    this.selectedIds = [];
  },

  _renderTabs: function() {
    var el = document.getElementById('tpl-pack-tabs');
    if (!el) return;
    el.innerHTML = this.packs.map(function(p, i) {
      return '<button class="tpl-pack-tab' + (i === 0 ? ' active' : '') + '" '
        + 'onclick="TPL.switchPack(' + i + ')">'
        + p.icon + ' ' + p.name
        + '</button>';
    }).join('');
  },

  switchPack: function(idx) {
    this.currentPack = idx;
    this.selectedIds = [];
    document.querySelectorAll('.tpl-pack-tab').forEach(function(t, i) {
      t.classList.toggle('active', i === idx);
    });
    this._renderPack(idx);
  },

  _renderPack: function(idx) {
    var pack     = this.packs[idx];
    var existing = PM.habits.map(function(h){ return h.name.toLowerCase(); });

    var iconEl = document.getElementById('tpl-pack-icon');
    var nameEl = document.getElementById('tpl-pack-name');
    var descEl = document.getElementById('tpl-pack-desc');
    if (iconEl) { iconEl.textContent = pack.icon; iconEl.style.background = pack.color; }
    if (nameEl) nameEl.textContent = pack.name;
    if (descEl) descEl.textContent = pack.desc;

    var listEl = document.getElementById('tpl-habit-list');
    if (!listEl) return;

    listEl.innerHTML = pack.habits.map(function(h) {
      var already = existing.indexOf(h.name.toLowerCase()) !== -1;
      return '<div class="tpl-habit-item' + (already ? '' : '') + '" '
        + 'id="tpl-item-' + h.id + '" '
        + (already ? '' : 'onclick="TPL.toggleItem(\'' + h.id + '\')"') + '>'
        + '<div class="tpl-habit-emoji">' + escapeHtml(h.emoji) + '</div>'
        + '<div class="tpl-habit-info">'
        + '<div class="tpl-habit-name">' + escapeHtml(h.name) + '</div>'
        + '<div class="tpl-habit-meta">' + escapeHtml(h.goal) + '</div>'
        + '<span class="tpl-habit-cat" style="background:rgba(255,144,106,0.1);color:var(--primary)">'
        + escapeHtml(h.category) + '</span>'
        + '</div>'
        + (already
          ? '<div class="tpl-already-badge">Added</div>'
          : '<div class="tpl-check" id="tpl-check-' + h.id + '"></div>')
        + '</div>';
    }).join('');

    this._syncBtn();
  },

  toggleItem: function(id) {
    var idx = this.selectedIds.indexOf(id);
    if (idx === -1) {
      this.selectedIds.push(id);
    } else {
      this.selectedIds.splice(idx, 1);
    }
    var itemEl  = document.getElementById('tpl-item-'  + id);
    var checkEl = document.getElementById('tpl-check-' + id);
    if (itemEl)  itemEl.classList.toggle('selected', this.selectedIds.indexOf(id) !== -1);
    if (checkEl) checkEl.innerHTML = this.selectedIds.indexOf(id) !== -1
      ? '<span class="material-symbols-outlined" style="font-size:16px;color:var(--primary-dark)">check</span>'
      : '';
    this._syncBtn();
  },

  _syncBtn: function() {
    var btn = document.getElementById('tpl-add-btn');
    if (!btn) return;
    var n = this.selectedIds.length;
    btn.disabled    = n === 0;
    btn.textContent = n
      ? 'ADD ' + n + ' HABIT' + (n !== 1 ? 'S' : '') + ' →'
      : 'ADD SELECTED HABITS';
  }
};

function tplSelectAll() {
  var pack     = TPL.packs[TPL.currentPack];
  var existing = PM.habits.map(function(h){ return h.name.toLowerCase(); });
  pack.habits.forEach(function(h) {
    var already = existing.indexOf(h.name.toLowerCase()) !== -1;
    if (!already && TPL.selectedIds.indexOf(h.id) === -1) {
      TPL.toggleItem(h.id);
    }
  });
}

function addTemplateHabits() {
  if (!TPL.selectedIds.length) return;

  var pack   = TPL.packs[TPL.currentPack];
  var habits = PM.habits;
  var added  = 0;

  TPL.selectedIds.forEach(function(selId) {
    var tpl = null;
    pack.habits.forEach(function(h) { if (h.id === selId) tpl = h; });
    if (!tpl) return;

    habits.push({
      id:       Date.now() + added,
      name:     tpl.name,
      category: tpl.category,
      emoji:    tpl.emoji,
      goal:     tpl.goal,
      unit:     tpl.unit,
      target:   tpl.target,
      done:     false,
      progress: 0,
      color:    tpl.color
    });
    added++;
  });

  PM.habits = habits;

  var btn = document.getElementById('tpl-add-btn');
  if (btn) {
    btn.textContent      = '✓ ' + added + ' HABIT' + (added !== 1 ? 'S' : '') + ' ADDED!';
    btn.style.background = '#22c55e';
    btn.style.color      = '#052e16';
  }

  setTimeout(function() {
    TPL.close();
    navigate('habits');
  }, 900);
}

document.getElementById('tpl-modal-overlay').addEventListener('click', function(e) {
  if (e.target === this) TPL.close();
});


// ============================================================
// INTENTION SETTING + SESSION COMPLETION SYSTEM
// ============================================================

var INTENT = {
  currentText:     '',
  currentDuration: 25,
  sessionStart:    null,
  currentOutcome:  null,

  SUGGESTIONS: [
    'Finish the report draft',
    'Study Chapter 4',
    'Write 500 words',
    'Clear email inbox',
    'Complete 3 problems',
    'Review my notes',
    'Plan next week',
    'Code the feature',
    'Read 20 pages',
    'Prepare presentation'
  ],

  get sessions() {
    return JSON.parse(localStorage.getItem('pm-intent-sessions') || '[]');
  },
  saveSessions: function(s) {
    localStorage.setItem('pm-intent-sessions', JSON.stringify(s));
  },

  // ── Open the intention modal ──
  open: function() {
    this.currentText     = '';
    this.currentDuration = focusTotal / 60; // sync with current timer setting
    this.currentOutcome  = null;

    // Sync duration chips to current timer
    document.querySelectorAll('.intent-dur-chip').forEach(function(c) {
      var mins = parseInt(c.getAttribute('data-mins'));
      c.classList.toggle('active', mins === INTENT.currentDuration);
    });

    // Render suggestions from today's incomplete habits
    this._renderSuggestions();

    // Reset textarea
    var ta = document.getElementById('intent-text');
    if (ta) {
      ta.value = '';
      ta.oninput = function() {
        INTENT.currentText = this.value;
        var cc = document.getElementById('intent-char-count');
        if (cc) cc.textContent = this.value.length;
      };
    }
    var cc = document.getElementById('intent-char-count');
    if (cc) cc.textContent = '0';

    document.getElementById('intent-overlay').classList.add('open');
    setTimeout(function() {
      var ta = document.getElementById('intent-text');
      if (ta) ta.focus();
    }, 300);
  },

  _renderSuggestions: function() {
    var el = document.getElementById('intent-suggestions');
    if (!el) return;

    // Mix habit names + preset suggestions
    var habits     = PM.habits.filter(function(h){ return !h.done; });
    var habitNames = habits.slice(0, 3).map(function(h){
      return 'Work on: ' + h.name;
    });
    var mixed = habitNames.concat(
      this.SUGGESTIONS.sort(function(){ return Math.random()-0.5; }).slice(0, 5)
    );

    el.innerHTML = mixed.map(function(s) {
      return '<div class="intent-suggestion-chip" onclick="INTENT.useSuggestion(\'' + s.replace(/'/g, "\\'") + '\')">'
        + s + '</div>';
    }).join('');
  },

  useSuggestion: function(text) {
    var ta = document.getElementById('intent-text');
    if (ta) {
      ta.value          = text;
      INTENT.currentText = text;
      var cc = document.getElementById('intent-char-count');
      if (cc) cc.textContent = text.length;
      ta.focus();
    }
    // Highlight selected chip
    document.querySelectorAll('.intent-suggestion-chip').forEach(function(c) {
      c.style.borderColor = c.textContent.trim() === text
        ? 'var(--primary)' : '';
      c.style.color = c.textContent.trim() === text
        ? 'var(--primary)' : '';
    });
  },

  setDuration: function(mins, el) {
    this.currentDuration = mins;
    document.querySelectorAll('.intent-dur-chip').forEach(function(c) {
      c.classList.remove('active');
    });
    if (el) el.classList.add('active');
    // Also update the focus timer
    setTimer(mins, document.querySelector('#s-focus .chip[onclick*="' + mins + '"]') || document.createElement('button'));
  },

  startSession: function() {
    var ta   = document.getElementById('intent-text');
    var text = ta ? ta.value.trim() : '';
    this.currentText  = text;
    this.sessionStart = Date.now();

    // Close overlay
    document.getElementById('intent-overlay').classList.remove('open');

    // Start the focus timer
    if (!focusRunning) toggleFocus();
  },

  skip: function() {
    this.currentText  = '';
    this.sessionStart = Date.now();
    document.getElementById('intent-overlay').classList.remove('open');
    if (!focusRunning) toggleFocus();
  },

  // ── Called when focus timer reaches 0 ──
  onTimerComplete: function() {
    var elapsed = this.sessionStart
      ? Math.round((Date.now() - this.sessionStart) / 60000)
      : this.currentDuration;

    // Save session to focus sessions store
    var sessions = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
    sessions.push({
      timestamp: Date.now(),
      duration:  elapsed,
      intention: this.currentText,
      outcome:   null // filled in after review
    });
    localStorage.setItem('pm-focus-sessions', JSON.stringify(sessions));

    // Show completion screen
    this._showSummary(elapsed);
  },

  _showSummary: function(elapsed) {
    // Stats
    var sessions     = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
    var todayStr     = new Date().toDateString();
    var todaySess    = sessions.filter(function(s) {
      return new Date(s.timestamp).toDateString() === todayStr;
    });
    var intentSess   = sessions.filter(function(s) { return s.intention; });
    var successSess  = intentSess.filter(function(s) { return s.outcome === true; });
    var rate         = intentSess.length
      ? Math.round(successSess.length / intentSess.length * 100)
      : 0;

    // Focus streak (consecutive sessions with intentions)
    var focusStreak = 0;
    for (var i = sessions.length - 1; i >= 0; i--) {
      if (sessions[i].intention) focusStreak++;
      else break;
    }

    this._setText('ic-stat-time',     elapsed + 'm');
    this._setText('ic-stat-sessions', todaySess.length);
    this._setText('ic-stat-rate',     rate + '%');

    // Intention review box
    var revEl = document.getElementById('ic-intention-review');
    if (revEl) {
      revEl.innerHTML = this.currentText
        ? '<div class="intent-review-box" style="margin-bottom:16px">'
          + '<div class="intent-review-label">Your Intention</div>'
          + '<div class="intent-review-text">"' + this.currentText + '"</div>'
          + '</div>'
        : '';
    }

    // Outcome section — only show if there was an intention
    var outEl = document.getElementById('ic-outcome-section');
    if (outEl) outEl.style.display = this.currentText ? 'block' : 'none';

    // Done button (hidden until outcome selected or no intention)
    var doneBtn = document.getElementById('ic-done-btn');
    if (doneBtn) doneBtn.style.display = this.currentText ? 'none' : 'block';

    // Streak banner
    var bannerEl = document.getElementById('ic-streak-banner');
    if (bannerEl && focusStreak >= 3) {
      bannerEl.style.display = 'flex';
      this._setText('ic-streak-text', focusStreak + '-Session Focus Streak!');
      this._setText('ic-streak-sub', 'You\'ve set intentions ' + focusStreak + ' times in a row');
    } else if (bannerEl) {
      bannerEl.style.display = 'none';
    }

    // Result header
    if (elapsed >= this.currentDuration * 0.8) {
      this._setText('ic-result-emoji', '✅');
      this._setText('ic-result-title', 'Session Complete!');
      this._setText('ic-result-sub',   'Great work. Here\'s your recap.');
    } else {
      this._setText('ic-result-emoji', '⚡');
      this._setText('ic-result-title', 'Session Saved');
      this._setText('ic-result-sub',   'Partial session logged. Every bit counts.');
    }

    // Recent history
    var histEl  = document.getElementById('ic-history-list');
    var histLbl = document.getElementById('ic-history-label');
    var recent  = sessions.slice(-4).reverse();
    if (histEl && recent.length > 1) {
      if (histLbl) histLbl.style.display = 'block';
      histEl.innerHTML = recent.slice(1).map(function(s) {
        var dot  = s.outcome === true ? 'yes' : s.outcome === false ? 'no' : 'skip';
        var label = s.intention || 'No intention set';
        var when  = new Date(s.timestamp).toLocaleTimeString('en-US', { hour:'2-digit', minute:'2-digit' });
        return '<div class="intent-history-item">'
          + '<div class="intent-history-dot ' + dot + '"></div>'
          + '<div style="flex:1">'
          + '<div style="font-size:12px;font-weight:700;color:var(--text)">' + label + '</div>'
          + '<div style="font-size:11px;color:var(--text-sub);margin-top:2px">'
          + s.duration + ' min · ' + when
          + '</div>'
          + '</div>'
          + (s.outcome === true
            ? '<span style="font-size:12px;color:#22c55e;font-weight:800">✓</span>'
            : s.outcome === false
              ? '<span style="font-size:12px;color:#ff716c;font-weight:800">✕</span>'
              : '')
          + '</div>';
      }).join('');
    }

    document.getElementById('intent-complete-overlay').classList.add('open');
  },

  recordOutcome: function(success) {
    // Update last session's outcome
    var sessions = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
    if (sessions.length) {
      sessions[sessions.length - 1].outcome = success;
      localStorage.setItem('pm-focus-sessions', JSON.stringify(sessions));
    }

    // Visual feedback on buttons
    var yesBtn = document.querySelector('.intent-outcome-btn.yes');
    var noBtn  = document.querySelector('.intent-outcome-btn.no');
    if (success) {
      if (yesBtn) { yesBtn.style.background = 'rgba(34,197,94,0.2)'; yesBtn.style.transform = 'scale(1.04)'; }
      if (noBtn)  noBtn.style.opacity = '0.4';
    } else {
      if (noBtn)  { noBtn.style.background = 'rgba(255,113,108,0.2)'; noBtn.style.transform = 'scale(1.04)'; }
      if (yesBtn) yesBtn.style.opacity = '0.4';
    }

    // Show a quick message then reveal done button
    var outEl = document.getElementById('ic-outcome-section');
    setTimeout(function() {
      if (outEl) outEl.style.display = 'none';
      var msg = document.createElement('div');
      msg.style.cssText = 'text-align:center;padding:14px 0 16px;font-size:15px;font-weight:700;color:var(--text)';
      msg.textContent = success
        ? '🎉 Logged as success. Keep stacking wins.'
        : '💪 Logged. Reflect and aim sharper next time.';
      if (outEl && outEl.parentNode) {
        outEl.parentNode.insertBefore(msg, outEl.nextSibling);
      }
      var doneBtn = document.getElementById('ic-done-btn');
      if (doneBtn) doneBtn.style.display = 'block';
    }, 700);
  },

  closeSummary: function() {
    document.getElementById('intent-complete-overlay').classList.remove('open');
    this.currentText     = '';
    this.currentOutcome  = null;
    this.sessionStart    = null;
    // Refresh progress
    if (document.getElementById('s-performance').classList.contains('active')) {
      renderProgress();
    }
  },

  _setText: function(id, val) {
    var el = document.getElementById(id);
    if (el) el.textContent = val;
  }
};

// ============================================================
// SHAREABLE TODAY'S CARD SYSTEM
// ============================================================

var SHARECARD = {
  currentTheme: 'dark',

  THEMES: {
    dark: {
      bg:        '#0e0e0e',
      bgCard:    '#1a1a1a',
      accent:    '#ff906a',
      accent2:   '#fc7d75',
      text:      '#ffffff',
      textSub:   'rgba(255,255,255,0.5)',
      statBg:    'rgba(255,255,255,0.06)',
      pillBg:    'rgba(255,144,106,0.12)',
      glow1:     '#ff906a',
      glow2:     '#fc7d75',
      dateBg:    'rgba(255,144,106,0.15)',
      dateColor: '#ff906a'
    },
    fire: {
      bg:        '#1a0800',
      bgCard:    '#2a1200',
      accent:    '#ff6a00',
      accent2:   '#ff906a',
      text:      '#fff8f0',
      textSub:   'rgba(255,240,220,0.5)',
      statBg:    'rgba(255,106,0,0.1)',
      pillBg:    'rgba(255,106,0,0.15)',
      glow1:     '#ff6a00',
      glow2:     '#ff3d00',
      dateBg:    'rgba(255,106,0,0.2)',
      dateColor: '#ff9a50'
    },
    midnight: {
      bg:        '#000010',
      bgCard:    '#0d0d25',
      accent:    '#7c6aff',
      accent2:   '#a78bfa',
      text:      '#ffffff',
      textSub:   'rgba(255,255,255,0.45)',
      statBg:    'rgba(124,106,255,0.1)',
      pillBg:    'rgba(124,106,255,0.15)',
      glow1:     '#7c6aff',
      glow2:     '#a78bfa',
      dateBg:    'rgba(124,106,255,0.2)',
      dateColor: '#a78bfa'
    },
    aura: {
      bg:        '#0f0a1e',
      bgCard:    '#1a1230',
      accent:    '#d946ef',
      accent2:   '#a855f7',
      text:      '#ffffff',
      textSub:   'rgba(255,255,255,0.45)',
      statBg:    'rgba(217,70,239,0.1)',
      pillBg:    'rgba(217,70,239,0.15)',
      glow1:     '#d946ef',
      glow2:     '#a855f7',
      dateBg:    'rgba(217,70,239,0.2)',
      dateColor: '#e879f9'
    },
    forest: {
      bg:        '#020f02',
      bgCard:    '#071407',
      accent:    '#22c55e',
      accent2:   '#4ade80',
      text:      '#f0fff4',
      textSub:   'rgba(240,255,244,0.45)',
      statBg:    'rgba(34,197,94,0.1)',
      pillBg:    'rgba(34,197,94,0.15)',
      glow1:     '#22c55e',
      glow2:     '#16a34a',
      dateBg:    'rgba(34,197,94,0.2)',
      dateColor: '#4ade80'
    },
    ocean: {
      bg:        '#00111a',
      bgCard:    '#001e2e',
      accent:    '#0ea5e9',
      accent2:   '#38bdf8',
      text:      '#f0f9ff',
      textSub:   'rgba(240,249,255,0.45)',
      statBg:    'rgba(14,165,233,0.1)',
      pillBg:    'rgba(14,165,233,0.15)',
      glow1:     '#0ea5e9',
      glow2:     '#0284c7',
      dateBg:    'rgba(14,165,233,0.2)',
      dateColor: '#38bdf8'
    }
  },

  QUOTES: [
    'Small steps. Big momentum.',
    'Consistency is the only secret.',
    'Show up. Stack wins.',
    'Every rep compounds.',
    'One day at a time.',
    'Build the person first.',
    'Progress over perfection.',
    'Discipline is freedom.',
    'Win the morning. Win the day.',
    'Systems over goals.'
  ],

  open: function() {
    this.render();
    document.getElementById('share-modal-overlay').classList.add('open');
  },

  close: function() {
    document.getElementById('share-modal-overlay').classList.remove('open');
  },

  setTheme: function(theme, el) {
    this.currentTheme = theme;
    document.querySelectorAll('.sc-theme-dot').forEach(function(d) {
      d.classList.remove('active');
    });
    if (el) el.classList.add('active');
    this.render();
  },

  _getData: function() {
    var habits  = PM.habits;
    var total   = habits.length || 1;
    var done    = habits.filter(function(h){ return h.done; }).length;
    var pct     = Math.round(done / total * 100);
    var stats   = getProgressStats();
    var msData  = typeof MS !== 'undefined' ? MS.compute() : { total: 0 };
    var tier    = typeof MS !== 'undefined' ? MS.getTier(msData.total) : { label: 'RISING' };
    var fz      = typeof FZ !== 'undefined' ? FZ.data : { tokens: 0 };

    var sessions = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
    var todayStr = new Date().toDateString();
    var todayMins = 0;
    sessions.forEach(function(s) {
      if (new Date(s.timestamp).toDateString() === todayStr) {
        todayMins += s.duration || 0;
      }
    });

    var quote = this.QUOTES[new Date().getDay() % this.QUOTES.length];
    var dateStr = new Date().toLocaleDateString('en-US', {
      weekday: 'short', month: 'short', day: 'numeric'
    });

    return {
      habits:      habits,
      done:        done,
      total:       total,
      pct:         pct,
      streak:      stats.currentStreak,
      score:       msData.total,
      tier:        tier.label,
      focusMins:   todayMins,
      quote:       quote,
      dateStr:     dateStr
    };
  },

  render: function() {
    var d  = this._getData();
    var t  = this.THEMES[this.currentTheme];
    var el = document.getElementById('share-card');
    if (!el) return;

    var topHabits = d.habits.slice(0, 4);

    var habitsHtml = topHabits.map(function(h) {
      var isDone = h.done;
      return '<div class="sc-habit-row">'
        + '<div class="sc-habit-dot" style="background:' + (isDone ? t.accent : t.textSub) + '"></div>'
        + '<div class="sc-habit-name" style="color:' + t.text + '">' + escapeHtml(h.name) + '</div>'
        + '<div class="sc-habit-status" style="color:' + (isDone ? t.accent : t.textSub) + '">'
        + (isDone ? '✓' : '○') + '</div>'
        + '</div>';
    }).join('');

    if (d.habits.length > 4) {
      habitsHtml += '<div style="font-size:10px;font-weight:700;color:' + t.textSub + ';padding:6px 0">+'
        + (d.habits.length - 4) + ' more habits</div>';
    }

    el.style.background = t.bg;
    el.innerHTML =
      // Background layers
      '<div class="sc-bg">'
      + '<div class="sc-bg-base" style="background:' + t.bg + '"></div>'
      + '<div class="sc-bg-glow1" style="background:' + t.glow1 + '"></div>'
      + '<div class="sc-bg-glow2" style="background:' + t.glow2 + '"></div>'
      + '<div class="sc-bg-grid"></div>'
      + '</div>'

      // Content
      + '<div class="sc-content">'

      // Top row
      + '<div class="sc-top">'
      + '<div class="sc-logo">'
      + '<span class="sc-logo-bolt" style="color:' + t.accent + '">⚡</span>'
      + '<span class="sc-logo-text" style="color:' + t.accent + '">PEAK<span style="color:' + t.text + '">MOMENTUM</span></span>'
      + '</div>'
      + '<div class="sc-date-chip" style="background:' + t.dateBg + ';color:' + t.dateColor + '">'
      + d.dateStr + '</div>'
      + '</div>'

      // Score section
      + '<div class="sc-middle">'
      + '<div class="sc-score-row">'
      + '<div class="sc-score-num" style="color:' + t.accent + '">' + d.score + '</div>'
      + '<div class="sc-score-label" style="color:' + t.text + '">/100</div>'
      + '</div>'
      + '<div class="sc-tier-text" style="color:' + t.text + '">' + d.tier + '</div>'
      + '<div class="sc-sub-text" style="color:' + t.text + '">'
      + d.done + '/' + d.total + ' habits · ' + d.streak + ' day streak'
      + '</div>'
      + '</div>'

      // Progress bar
      + '<div class="sc-progress-bar-wrap" style="background:' + t.statBg + '">'
      + '<div class="sc-progress-bar-fill" style="width:' + d.pct + '%;background:' + t.accent + '"></div>'
      + '</div>'

      // Habit list
      + '<div style="margin-bottom:16px">' + habitsHtml + '</div>'

      // Stats pills
      + '<div class="sc-stats-row">'
      + '<div class="sc-stat-pill" style="background:' + t.statBg + '">'
      + '<div class="sc-stat-val" style="color:' + t.accent + '">' + d.pct + '%</div>'
      + '<div class="sc-stat-lbl" style="color:' + t.text + '">Today</div>'
      + '</div>'
      + '<div class="sc-stat-pill" style="background:' + t.statBg + '">'
      + '<div class="sc-stat-val" style="color:' + t.accent + '">' + d.streak + '</div>'
      + '<div class="sc-stat-lbl" style="color:' + t.text + '">Streak</div>'
      + '</div>'
      + '<div class="sc-stat-pill" style="background:' + t.statBg + '">'
      + '<div class="sc-stat-val" style="color:' + t.accent + '">'
      + (d.focusMins >= 60
          ? Math.floor(d.focusMins / 60) + 'h' + (d.focusMins % 60 ? (d.focusMins % 60) + 'm' : '')
          : d.focusMins + 'm')
      + '</div>'
      + '<div class="sc-stat-lbl" style="color:' + t.text + '">Focus</div>'
      + '</div>'
      + '</div>'

      // Bottom
      + '<div class="sc-bottom">'
      + '<div class="sc-quote" style="color:' + t.text + '">"' + d.quote + '"</div>'
      + '<div class="sc-watermark" style="color:' + t.text + '">peakmomentum.app</div>'
      + '</div>'

      + '</div>'; // /sc-content
  },

  // ── Export to PNG using html2canvas ──
  _getCanvas: async function() {
    if (typeof html2canvas === 'undefined') {
      await this._loadHtml2Canvas();
    }
    var el = document.getElementById('share-card');
    return await html2canvas(el, {
      scale:           2,
      useCORS:         true,
      backgroundColor: null,
      logging:         false
    });
  },

  _loadHtml2Canvas: function() {
    return new Promise(function(resolve, reject) {
      var s  = document.createElement('script');
      s.src  = 'https://cdnjs.cloudflare.com/ajax/libs/html2canvas/1.4.1/html2canvas.min.js';
      s.onload  = resolve;
      s.onerror = reject;
      document.head.appendChild(s);
    });
  },

  download: async function() {
    try {
      var btn = document.querySelector('.share-action-btn');
      var canvas = await this._getCanvas();
      var link   = document.createElement('a');
      var date   = new Date().toISOString().slice(0, 10);
      link.download = 'peakmomentum-' + date + '.png';
      link.href     = canvas.toDataURL('image/png');
      link.click();
    } catch(e) {
      alert('Download failed. Try the Copy Image option instead.');
    }
  },

  copyImage: async function() {
    try {
      var canvas = await this._getCanvas();
      canvas.toBlob(async function(blob) {
        try {
          await navigator.clipboard.write([
            new ClipboardItem({ 'image/png': blob })
          ]);
          SHARECARD._showToast('✓ Image copied to clipboard!');
        } catch(e) {
          SHARECARD._showToast('Copy not supported — use Download instead');
        }
      }, 'image/png');
    } catch(e) {
      this._showToast('Failed to generate image');
    }
  },

  shareNative: async function() {
    try {
      var canvas = await this._getCanvas();
      canvas.toBlob(async function(blob) {
        var file = new File([blob], 'peakmomentum.png', { type: 'image/png' });
        if (navigator.share && navigator.canShare({ files: [file] })) {
          var d = SHARECARD._getData();
          await navigator.share({
            title: 'My PeakMomentum',
            text:  'Day ' + d.streak + ' streak · ' + d.score + '/100 momentum score · ' + d.pct + '% today\n#PeakMomentum',
            files: [file]
          });
        } else {
          SHARECARD.download();
        }
      }, 'image/png');
    } catch(e) {
      if (e.name !== 'AbortError') this._showToast('Share failed — downloaded instead');
    }
  },

  copyStats: function() {
    var d    = this._getData();
    var text = '⚡ PeakMomentum · ' + d.dateStr + '\n'
      + '━━━━━━━━━━━━━━━━━━\n'
      + '🎯 Score: ' + d.score + '/100 · ' + d.tier + '\n'
      + '✅ Today: ' + d.done + '/' + d.total + ' habits (' + d.pct + '%)\n'
      + '🔥 Streak: ' + d.streak + ' days\n'
      + (d.focusMins ? '⏱ Focus: ' + d.focusMins + 'm today\n' : '')
      + '━━━━━━━━━━━━━━━━━━\n'
      + '#PeakMomentum #HabitTracking';

    navigator.clipboard.writeText(text).then(function() {
      SHARECARD._showToast('✓ Stats copied to clipboard!');
    }).catch(function() {
      var ta = document.createElement('textarea');
      ta.value = text;
      document.body.appendChild(ta);
      ta.select();
      document.execCommand('copy');
      ta.remove();
      SHARECARD._showToast('✓ Stats copied!');
    });
  },

  _showToast: function(msg) {
    var existing = document.getElementById('share-toast');
    if (existing) existing.remove();
    var toast = document.createElement('div');
    toast.id  = 'share-toast';
    toast.style.cssText =
      'position:fixed;bottom:120px;left:50%;transform:translateX(-50%);'
      + 'background:var(--primary);color:var(--primary-dark);'
      + 'padding:12px 22px;border-radius:14px;font-weight:900;font-size:13px;'
      + 'z-index:9999;white-space:nowrap;'
      + 'box-shadow:0 8px 24px rgba(255,144,106,0.4);'
      + 'animation:slideUp 0.3s ease';
    toast.textContent = msg;
    document.body.appendChild(toast);
    setTimeout(function() {
      toast.style.opacity    = '0';
      toast.style.transition = 'opacity 0.4s';
    }, 2200);
    setTimeout(function() { toast.remove(); }, 2700);
  }
};

// Close on overlay click
document.getElementById('share-modal-overlay').addEventListener('click', function(e) {
  if (e.target === this) SHARECARD.close();
});

// ============================================================
// AI COACH SYSTEM
// ============================================================
// ============================================================
// AI COACH — Real Gemini Chat
// ============================================================
var chatHistory = [];
var coachInitialized = false;

function appendCoachMessage(role, text) {
  var container = document.getElementById('chat-messages');
  if (!container) return;
  var div = document.createElement('div');
  div.style.cssText = 'display:flex;flex-direction:column;gap:6px;' + (role === 'user' ? 'align-items:flex-end' : 'align-items:flex-start');

  if (role === 'ai') {
    div.innerHTML =
      '<div style="display:flex;align-items:center;gap:8px;">'
      + '<div style="width:28px;height:28px;border-radius:50%;background:var(--primary);display:flex;align-items:center;justify-content:center;">'
      + '<span class="material-symbols-outlined" style="font-size:14px;color:var(--primary-dark)">auto_awesome</span></div>'
      + '<span style="font-size:10px;font-weight:800;text-transform:uppercase;letter-spacing:.08em;color:var(--text-sub)">Gemini AI</span></div>'
      + '<div class="card" style="margin-bottom:0;border-radius:18px 18px 18px 4px;max-width:90%;">'
      + '<p style="font-size:14px;line-height:1.6;margin:0;">' + text + '</p></div>';
  } else {
    div.innerHTML =
      '<div class="card" style="margin-bottom:0;border-radius:18px 18px 4px 18px;max-width:90%;background:color-mix(in srgb,var(--primary) 15%,var(--bg-card));">'
      + '<p style="font-size:14px;line-height:1.6;margin:0;font-weight:600;">' + text + '</p></div>';
  }

  container.appendChild(div);
  container.scrollTop = container.scrollHeight;
}

function appendCoachTyping() {
  var container = document.getElementById('chat-messages');
  if (!container) return;
  var div = document.createElement('div');
  div.id = 'coach-typing-indicator';
  div.style.cssText = 'display:flex;align-items:center;gap:8px;';
  div.innerHTML =
    '<div style="width:28px;height:28px;border-radius:50%;background:var(--primary);display:flex;align-items:center;justify-content:center;">'
    + '<span class="material-symbols-outlined" style="font-size:14px;color:var(--primary-dark)">auto_awesome</span></div>'
    + '<div class="card" style="margin-bottom:0;border-radius:18px;padding:12px 16px;">'
    + '<div style="display:flex;gap:4px;align-items:center;">'
    + '<div style="width:6px;height:6px;border-radius:50%;background:var(--text-sub);animation:coachBounce 1s infinite 0s"></div>'
    + '<div style="width:6px;height:6px;border-radius:50%;background:var(--text-sub);animation:coachBounce 1s infinite 0.2s"></div>'
    + '<div style="width:6px;height:6px;border-radius:50%;background:var(--text-sub);animation:coachBounce 1s infinite 0.4s"></div>'
    + '</div></div>';
  container.appendChild(div);
  container.scrollTop = container.scrollHeight;

  // Add bounce animation if not already added
  if (!document.getElementById('coach-bounce-style')) {
    var style = document.createElement('style');
    style.id = 'coach-bounce-style';
    style.textContent = '@keyframes coachBounce{0%,80%,100%{transform:translateY(0)}40%{transform:translateY(-6px)}}';
    document.head.appendChild(style);
  }
}

function removeCoachTyping() {
  var t = document.getElementById('coach-typing-indicator');
  if (t) t.remove();
}

async function sendCoachMessage(quickText) {
  var input = document.getElementById('coach-input');
  var sendBtn = document.getElementById('coach-send-btn');
  var text = quickText || (input ? input.value.trim() : '');
  if (!text) return;

  if (input) input.value = '';
  if (sendBtn) sendBtn.style.pointerEvents = 'none';

  appendCoachMessage('user', text);

  // Hide quick prompts after first message
  var qp = document.getElementById('chat-quick-prompts');
  if (qp) qp.style.display = 'none';

  // Build context from user data
  var stats = getProgressStats();
  var habits = PM.habits;
  var done = habits.filter(function(h){ return h.done; }).length;

  // Add to history
  chatHistory.push({ role: 'user', parts: [{ text: text }] });

  appendCoachTyping();

  // System context injected on first message
  var systemContext = 'You are an elite personal habit coach inside PeakMomentum app. '
    + 'User data: streak=' + stats.currentStreak + ' days, '
    + 'best streak=' + stats.bestStreak + ' days, '
    + 'today=' + done + '/' + habits.length + ' habits done, '
    + 'habits: ' + habits.map(function(h){ return h.name; }).join(', ') + '. '
    + 'Be direct, punchy, motivating. Max 3 sentences. No fluff.';

  var contentsToSend = chatHistory.length === 1
    ? [{ role: 'user', parts: [{ text: systemContext + '\n\nUser says: ' + text }] }]
    : chatHistory;

  try {
    var res = await fetch(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=' + AI_QUOTE_KEY,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contents: contentsToSend,
          generationConfig: { temperature: 0.85, maxOutputTokens: 200 }
        })
      }
    );
    var data = await res.json();
    removeCoachTyping();
    var reply = data.candidates?.[0]?.content?.parts?.[0]?.text?.trim()
      || 'Keep going. Every habit done today compounds into the person you\'re becoming.';
    chatHistory.push({ role: 'model', parts: [{ text: reply }] });
    appendCoachMessage('ai', reply);
  } catch(err) {
    removeCoachTyping();
    appendCoachMessage('ai', 'Keep going. Every small step builds your momentum.');
  }

  if (sendBtn) sendBtn.style.pointerEvents = 'auto';
}

var COACH = {
  init: function() {
    // Coach quote
    var COACH_QUOTES = [
      'A coach is someone who tells you what you don\'t want to hear.',
      'Champions are made in the moments they want to quit.',
      'Your only competition is who you were yesterday.',
      'The pain of discipline weighs ounces. Regret weighs tons.',
      'Don\'t wish it were easier. Wish you were better.',
      'Push yourself because no one else will do it for you.',
      'Great things never come from comfort zones.',
      'Be the hardest worker in the room.',
      'Success is the sum of small efforts repeated daily.',
      'Believe in the process. Trust the grind.',
    ];
    var cqEl = document.getElementById('coach-quote-text');
    if (cqEl) {
      cqEl.textContent = '\u201C' + COACH_QUOTES[new Date().getDate() % COACH_QUOTES.length] + '\u201D';
    }

    // Personalized welcome on first open
    if (!coachInitialized) {
      coachInitialized = true;
      var stats = getProgressStats();
      var habits = PM.habits;
      var done = habits.filter(function(h){ return h.done; }).length;
      var welcomeEl = document.getElementById('coach-welcome-msg');
      if (welcomeEl) {
        var msg = stats.currentStreak >= 7
          ? '🔥 ' + stats.currentStreak + '-day streak! You\'re in elite mode. Ask me anything to push further.'
          : done === habits.length && habits.length > 0
          ? '🎉 All habits done today! Ask me how to keep this momentum going.'
          : 'Hey! I\'ve checked your data — ' + done + '/' + habits.length + ' habits done today, ' + stats.currentStreak + '-day streak. Ask me anything!';
        welcomeEl.textContent = msg;
      }
    }
  }
};

// ============================================================
// TRACK ENGINE
// ============================================================
var TRACK = {
  addPerson: function() {
    var nameInput = document.getElementById('track-name-input');
    var limitInput = document.getElementById('track-limit-input');
    if (!nameInput || !limitInput) return;
    
    var name = nameInput.value.trim();
    var limit = parseInt(limitInput.value) || 120;
    if (!name) return;
    
    var view = document.getElementById('track-p-view') ? document.getElementById('track-p-view').checked : true;
    var enforce = document.getElementById('track-p-limit') ? document.getElementById('track-p-limit').checked : false;
    var dash = document.getElementById('track-p-dash') ? document.getElementById('track-p-dash').checked : false;
    
    var users = getTrackingUsers();
    users.push({
      id: Date.now(),
      name: name,
      allowView: view,
      allowLimits: enforce,
      allowDash: dash,
      limit: limit,
      used: Math.floor(Math.random() * (limit / 2))
    });
    setTrackingUsers(users);
    
    nameInput.value = '';
    limitInput.value = '';
    if (document.getElementById('track-p-view')) document.getElementById('track-p-view').checked = true;
    if (document.getElementById('track-p-limit')) document.getElementById('track-p-limit').checked = false;
    if (document.getElementById('track-p-dash')) document.getElementById('track-p-dash').checked = false;
    
    this.render();
    if (typeof renderTracking === 'function') renderTracking();
  },
  
  removePerson: function(id) {
    var users = getTrackingUsers();
    users = users.filter(function(u) { return u.id !== id; });
    setTrackingUsers(users);
    this.render();
    if (typeof renderTracking === 'function') renderTracking();
  },
  
  render: function() {
    // ── Tracking quote ──
    var TRACKING_QUOTES = [
      'Accountability is the glue that bonds commitment to results.',
      'When we help others grow, we grow alongside them.',
      'Shared goals build unbreakable momentum.',
      'Surround yourself with people who hold you to a higher standard.',
      'Support your peers, track progress, succeed together.',
      'Consistency thrives when it is shared.',
      'Accountability breeds response-ability.',
      'Together we go further. Elevate those around you.'
    ];
    var tqEl = document.getElementById('tracking-quote-text');
    if (tqEl) {
      var tqIdx = new Date().getDate() % TRACKING_QUOTES.length;
      tqEl.textContent = '“' + TRACKING_QUOTES[tqIdx] + '”';
    }

    var list = document.getElementById('track-people-list');
    if (!list) return;
    var users = getTrackingUsers();
    if (!users.length) {
      list.innerHTML = '<div style="text-align:center;padding:24px;color:var(--text-sub);font-size:13px">No one is being tracked yet.</div>';
      return;
    }
    
    var html = users.map(function(u) {
      var statusText = u.allowLimits && u.used >= u.limit ? '<span style="color:#ff716c;font-weight:bold">Limit Exceeded</span>' : '<span style="color:#4ade80">Active</span>';
      return '<div class="leader" style="margin-bottom:10px;padding:16px">'
        + '<div>'
        + '<div class="font-bold" style="font-size:15px">' + escapeHtml(u.name) + '</div>'
        + '<div class="text-xs text-on-surface-variant mt-1">Status: ' + statusText + '</div>'
        + '<div class="text-[11px] text-on-surface-variant mt-1">Limit: ' + u.limit + ' min | Used: ' + u.used + ' min</div>'
        + '</div>'
        + '<div style="display:flex;gap:8px;align-items:center">'
        + '<button onclick="TRACK.viewDetail(' + u.id + ')" class="btn-secondary" style="padding:6px 12px;font-size:12px">View Details</button>'
        + '<button onclick="TRACK.removePerson(' + u.id + ')" style="background:transparent;border:none;color:#ff716c;cursor:pointer;padding:4px"><span class="material-symbols-outlined" style="font-size:20px">delete</span></button>'
        + '</div>'
        + '</div>';
    }).join('');
    list.innerHTML = html;
  },
  
  viewDetail: function(id) {
    var users = getTrackingUsers();
    var u = users.find(function(user) { return user.id === id; });
    if (!u) return;
    
    var overlay = document.getElementById('track-detail-overlay');
    var content = document.getElementById('track-detail-content');
    if (!overlay || !content) return;
    
    var statusText = u.allowLimits && u.used >= u.limit ? '<span style="color:#ff716c;font-weight:black">BLOCK ACTIVE</span>' : '<span style="color:#4ade80;font-weight:black">ALLOW ACCESS</span>';
    
    content.innerHTML = '<div class="text-center mb-6">'
      + '<div style="font-size:48px;margin-bottom:8px">👤</div>'
      + '<h3 class="hf text-2xl font-black">' + escapeHtml(u.name) + '</h3>'
      + '<div class="text-xs text-on-surface-variant mt-1">ID: ' + u.id + '</div>'
      + '</div>'
      + '<div class="card mb-4" style="background:var(--bg-variant);padding:16px">'
      + '<div style="font-size:10px;font-weight:800;color:var(--text-sub);text-transform:uppercase;letter-spacing:0.08em;margin-bottom:12px">Usage Metrics</div>'
      + '<div style="display:flex;justify-content:space-between;margin-bottom:8px"><span style="font-size:13px;color:var(--text-sub)">Today\'s Screen Time</span><span style="font-size:13px;font-weight:bold">' + u.used + ' mins</span></div>'
      + '<div style="display:flex;justify-content:space-between;margin-bottom:8px"><span style="font-size:13px;color:var(--text-sub)">Daily Session Limit</span><span style="font-size:13px;font-weight:bold">' + u.limit + ' mins</span></div>'
      + '<div style="display:flex;justify-content:space-between"><span style="font-size:13px;color:var(--text-sub)">Status</span><span style="font-size:13px;font-weight:bold">' + statusText + '</span></div>'
      + '</div>'
      + '<div class="card" style="background:var(--bg-variant);padding:16px">'
      + '<div style="font-size:10px;font-weight:800;color:var(--text-sub);text-transform:uppercase;letter-spacing:0.08em;margin-bottom:12px">Permission Matrix</div>'
      + '<div style="display:flex;justify-content:space-between;margin-bottom:8px"><span style="font-size:13px;color:var(--text-sub)">View Data</span><span style="font-size:13px;font-weight:bold;color:var(--primary)">' + (u.allowView ? 'Yes' : 'No') + '</span></div>'
      + '<div style="display:flex;justify-content:space-between;margin-bottom:8px"><span style="font-size:13px;color:var(--text-sub)">Enforce Limits</span><span style="font-size:13px;font-weight:bold;color:var(--primary)">' + (u.allowLimits ? 'Yes' : 'No') + '</span></div>'
      + '<div style="display:flex;justify-content:space-between"><span style="font-size:13px;color:var(--text-sub)">Share Dashboard</span><span style="font-size:13px;font-weight:bold;color:var(--primary)">' + (u.allowDash ? 'Yes' : 'No') + '</span></div>'
      + '</div>';
      
    overlay.style.display = 'flex';
  },
  
  closeDetail: function() {
    var overlay = document.getElementById('track-detail-overlay');
    if (overlay) overlay.style.display = 'none';
  }
};

function renderFocusStats() {
  // ── Focus quote ──
  var FOCUS_QUOTES = [
    'Deep work is the superpower of the 21st century.',
    'The ability to focus is a skill. Train it daily.',
    'One hour of deep work beats four hours of distraction.',
    'Protect your focus like you protect your time.',
    'Flow state is not found. It is built.',
    'Shut the world out. Let the work in.',
    'Clarity comes from engagement, not thought.',
    'Do the deep work first. Everything else is noise.',
    'Your attention is your most valuable asset.',
    'Focus is saying no to a thousand things.',
    'The brain that multitasks is the brain that underperforms.',
    'One thing. Full attention. Right now.',
  ];
  var fqEl = document.getElementById('focus-quote-text');
  if (fqEl) {
    var fqIdx = new Date().getDate() % FOCUS_QUOTES.length;
    fqEl.textContent = '\u201C' + FOCUS_QUOTES[fqIdx] + '\u201D';
  }

  // ── Real session stats ──
  var sessions = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
  var todayStr = new Date().toDateString();

  // Today sessions
  var todaySessions = sessions.filter(function(s) {
    return new Date(s.timestamp).toDateString() === todayStr;
  });
  var todayMins = todaySessions.reduce(function(a, s) { return a + (s.duration || 0); }, 0);

  // This week sessions
  var today = new Date();
  var monday = new Date(today);
  monday.setDate(today.getDate() - ((today.getDay() + 6) % 7));
  monday.setHours(0, 0, 0, 0);
  var weekSessions = sessions.filter(function(s) {
    return new Date(s.timestamp) >= monday;
  });

  var sessEl = document.getElementById('focus-today-sessions');
  var minsEl = document.getElementById('focus-today-mins');
  var weekEl = document.getElementById('focus-week-sessions');

  if (sessEl) sessEl.textContent = todaySessions.length;
  if (minsEl) {
    if (todayMins >= 60) {
      minsEl.innerHTML = Math.floor(todayMins / 60) + '<span class="text-sm">h</span>' + (todayMins % 60 ? (todayMins % 60) + '<span class="text-sm">m</span>' : '');
    } else {
      minsEl.innerHTML = todayMins + '<span class="text-sm">m</span>';
    }
  }
  if (weekEl) weekEl.textContent = weekSessions.length;
}

function renderBreathingQuote() {
  var BREATHING_QUOTES = [
    'Breathe in calm. Breathe out chaos.',
    'The breath is the bridge between body and mind.',
    'One conscious breath can change your whole day.',
    'Inhale confidence. Exhale doubt.',
    'When in doubt, breathe it out.',
    'Your breath is always with you. Use it.',
    'Slow breath, slow mind, slow life — in the best way.',
    'Breathing is the reset button for your nervous system.',
    'Peace begins with a single breath.',
    'Control your breath, control your state.',
  ];
  var bqEl = document.getElementById('breathing-quote-text');
  if (bqEl) {
    var bqIdx = new Date().getDate() % BREATHING_QUOTES.length;
    bqEl.textContent = '\u201C' + BREATHING_QUOTES[bqIdx] + '\u201D';
  }
}

// ============================================================
// AI QUOTE CARD
// ============================================================
var AI_QUOTE_KEY = 'YOUR_GEMINI_API_KEY'; // same key you use for check-in
if (typeof CI !== 'undefined' && CI.GEMINI_KEY && CI.GEMINI_KEY !== 'YOUR_GEMINI_API_KEY') {
  AI_QUOTE_KEY = CI.GEMINI_KEY;
}

async function loadAIQuote() {
  var el = document.getElementById('ai-quote-text');
  if (!el) return;

  // Check cache — only refresh once per hour
  var cached = JSON.parse(localStorage.getItem('pm-ai-quote') || '{}');
  var now = Date.now();
  if (cached.text && cached.ts && (now - cached.ts) < 3600000) {
    el.textContent = cached.text;
    return;
  }

  el.style.opacity = '0.4';
  el.textContent = 'Generating your brief...';

  var stats = getProgressStats();
  var habits = PM.habits;
  var done = habits.filter(function(h){ return h.done; }).length;
  var total = habits.length;

  var prompt = 'You are an elite habit coach. Give ONE powerful, personalized motivational sentence (max 20 words). '
    + 'User data: streak=' + stats.currentStreak + ' days, '
    + 'today=' + done + '/' + total + ' habits done, '
    + 'best streak=' + stats.bestStreak + ' days. '
    + 'Be direct, punchy, no fluff. No quotes around the text.';

  try {
    var res = await fetch(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=' + AI_QUOTE_KEY,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: { maxOutputTokens: 60, temperature: 0.9 }
        })
      }
    );
    var data = await res.json();
    var text = data.candidates?.[0]?.content?.parts?.[0]?.text?.trim()
      || 'Every habit done today is a vote for the person you\'re becoming.';

    el.textContent = text;
    el.style.opacity = '1';
    localStorage.setItem('pm-ai-quote', JSON.stringify({ text: text, ts: Date.now() }));
  } catch(e) {
    var fallbacks = [
      'Every habit done today is a vote for the person you\'re becoming.',
      'Don\'t break the chain. Show up again today.',
      'Your streak is proof. Keep building.',
      'Small steps compound into massive results.',
      'The person you want to be does the work anyway.'
    ];
    var fb = fallbacks[Math.floor(Math.random() * fallbacks.length)];
    el.textContent = fb;
    el.style.opacity = '1';
  }
}

// ============================================================
// ACHIEVEMENTS SYSTEM
// ============================================================
function renderAchievements() {
  // ── Achievements quote ──
  var ACHIEVEMENTS_QUOTES = [
    'Celebrate every win, no matter how small.',
    'Every achievement starts with the decision to try.',
    'You are forging a version of yourself that cannot be stopped.',
    'Streak milestones are badges of honor. Wear them proudly.',
    'Patience, persistence, and perspiration make an unbeatable combination.',
    'The only limit to our realization of tomorrow will be our doubts of today.',
    'Success is a journey, not a destination. Value the progress.',
    'Be proud of how far you have come, and believe in how far you can go.'
  ];
  var acqEl = document.getElementById('achievements-quote-text');
  if (acqEl) {
    var acqIdx = new Date().getDate() % ACHIEVEMENTS_QUOTES.length;
    acqEl.textContent = '“' + ACHIEVEMENTS_QUOTES[acqIdx] + '”';
  }

  var stats = getProgressStats();
  var streak = stats.currentStreak;
  var bestStreak = stats.bestStreak;
  var perfectDays = stats.perfectDays || 0;

  // ── Momentum Score (reuse MS if available) ──
  var score = typeof MS !== 'undefined' ? MS.compute().total : 0;
  var TIERS = [
    { min: 90, label: 'LEGEND',   next: 100 },
    { min: 75, label: 'ELITE',    next: 90  },
    { min: 60, label: 'RISING',   next: 75  },
    { min: 40, label: 'BUILDING', next: 60  },
    { min: 0,  label: 'STARTING', next: 40  }
  ];
  var tier = TIERS[TIERS.length - 1];
  for (var i = 0; i < TIERS.length; i++) {
    if (score >= TIERS[i].min) { tier = TIERS[i]; break; }
  }

  var scoreEl = document.getElementById('ach-score');
  var levelNameEl = document.getElementById('ach-level-name');
  var scoreBarEl = document.getElementById('ach-score-bar');
  var nextTierEl = document.getElementById('ach-next-tier');
  var scoreDeltaEl = document.getElementById('ach-score-delta');

  if (scoreEl) scoreEl.textContent = score;
  if (levelNameEl) levelNameEl.textContent = tier.label;
  if (scoreBarEl) scoreBarEl.style.width = Math.min(score, 100) + '%';
  if (nextTierEl) nextTierEl.textContent = 'Next tier at ' + tier.next;

  // Week delta
  var hist = JSON.parse(localStorage.getItem('pm-score-history') || '{}');
  var weekAgo = new Date();
  weekAgo.setDate(weekAgo.getDate() - 7);
  var oldScore = hist[weekAgo.toDateString()] || 0;
  var delta = score - oldScore;
  if (scoreDeltaEl) {
    scoreDeltaEl.textContent = (delta >= 0 ? '+' : '') + delta + ' this week';
    scoreDeltaEl.style.color = delta >= 0 ? 'var(--primary)' : '#ff716c';
  }

  // ── Quick stats ──
  var streakEl = document.getElementById('ach-streak');
  var badgeCountEl = document.getElementById('ach-badge-count');
  var levelEl = document.getElementById('ach-level');
  if (streakEl) streakEl.textContent = streak;

  // ── Level Forge ──
  var LEVELS = [
    { label: 'Fast Start', req: 7  },
    { label: 'Building',   req: 14 },
    { label: 'Consistent', req: 21 },
    { label: 'Strong',     req: 30 },
    { label: 'Elite',      req: 45 },
    { label: 'Legend',     req: 60 },
    { label: 'Immortal',   req: 90 }
  ];
  var currentLevel = 0;
  for (var j = 0; j < LEVELS.length; j++) {
    if (streak >= LEVELS[j].req) currentLevel = j + 1;
  }
  var nextLevel = LEVELS[currentLevel];
  var prevReq = currentLevel > 0 ? LEVELS[currentLevel - 1].req : 0;
  var nextReq = nextLevel ? nextLevel.req : LEVELS[LEVELS.length - 1].req;
  var levelPct = nextLevel
    ? Math.round(((streak - prevReq) / (nextReq - prevReq)) * 100)
    : 100;

  if (levelEl) levelEl.textContent = 'L' + (currentLevel + 1);
  var levelTitleEl = document.getElementById('ach-level-title');
  var nextLevelTitleEl = document.getElementById('ach-next-level-title');
  var levelBarEl = document.getElementById('ach-level-bar');
  var levelProgressEl = document.getElementById('ach-level-progress');
  var levelRemainingEl = document.getElementById('ach-level-remaining');

  if (levelTitleEl) levelTitleEl.textContent = 'Level ' + (currentLevel + 1) + (currentLevel > 0 ? ' · ' + LEVELS[currentLevel - 1].label : ' · Beginner');
  if (nextLevelTitleEl) nextLevelTitleEl.textContent = nextLevel ? 'Level ' + (currentLevel + 2) : 'MAX';
  if (levelBarEl) levelBarEl.style.width = levelPct + '%';
  if (levelProgressEl) levelProgressEl.textContent = streak + ' / ' + nextReq + ' streak days';
  if (levelRemainingEl) levelRemainingEl.textContent = nextLevel ? (nextReq - streak) + ' days to next level' : 'Max level reached!';

  // Level grid
  var levelGrid = document.getElementById('ach-level-grid');
  if (levelGrid) {
    levelGrid.innerHTML = LEVELS.slice(0, 5).map(function(lv, i) {
      var unlocked = streak >= lv.req;
      var isCurrent = currentLevel === i + 1;
      return '<div class="rounded-2xl p-3 text-center" style="background:' +
        (isCurrent ? 'color-mix(in srgb,var(--primary) 14%,transparent);border:2px solid var(--primary)' :
         unlocked ? 'color-mix(in srgb,var(--primary) 10%,transparent)' :
         'var(--bg-variant);opacity:0.6') + '">'
        + '<div class="text-[10px] font-black ' + (unlocked ? 'text-primary' : 'text-on-surface-variant') + ' uppercase tracking-wider">L' + (i + 1) + '</div>'
        + '<div class="text-xs font-bold mt-1' + (isCurrent ? ' text-primary' : '') + '">' + (isCurrent ? 'Current' : unlocked ? lv.label : 'Locked') + '</div>'
        + '<div class="text-[10px] text-on-surface-variant mt-1">' + lv.req + 'd</div>'
        + '</div>';
    }).join('');
  }

  // ── Badges ──
  var ALL_BADGES = [
    { id: 'streak7',   icon: '🔥', name: 'Streak Lord',    desc: '7-day streak',    earned: streak >= 7   },
    { id: 'streak21',  icon: '⚡', name: 'Focus Beast',    desc: '21-day streak',   earned: streak >= 21  },
    { id: 'streak30',  icon: '💎', name: 'Diamond Mind',   desc: '30-day streak',   earned: streak >= 30  },
    { id: 'streak60',  icon: '👑', name: 'Iron Will',      desc: '60-day streak',   earned: streak >= 60  },
    { id: 'perfect1',  icon: '✅', name: 'Perfect Day',    desc: '100% in a day',   earned: perfectDays >= 1},
    { id: 'perfect7',  icon: '🏆', name: 'Perfect Week',   desc: '7 perfect days',  earned: perfectDays >= 7},
    { id: 'focus5',    icon: '🧠', name: 'Deep Worker',    desc: '5 focus sessions', earned: (function(){
        var s = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
        return s.length >= 5;
      })()
    },
    { id: 'focus20',   icon: '🚀', name: 'Flow State',     desc: '20 focus sessions',earned: (function(){
        var s = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
        return s.length >= 20;
      })()
    },
    { id: 'habit5',    icon: '🌱', name: 'Habit Builder',  desc: '5+ habits added', earned: PM.habits.length >= 5 },
    { id: 'shielded',  icon: '🛡️', name: 'Shielded',       desc: 'Used streak freeze',earned: (function(){
        var fz = JSON.parse(localStorage.getItem('pm-freeze') || '{}');
        return (fz.totalUsed || 0) >= 1;
      })()
    },
  ];

  var earnedBadges = ALL_BADGES.filter(function(b){ return b.earned; });
  if (badgeCountEl) badgeCountEl.textContent = earnedBadges.length;

  var badgeGrid = document.getElementById('ach-badge-grid');
  if (badgeGrid) {
    if (!ALL_BADGES.length) {
      badgeGrid.innerHTML = '<div style="text-align:center;padding:16px;color:var(--text-sub);font-size:13px;grid-column:span 3">Complete habits to earn badges!</div>';
    } else {
      badgeGrid.innerHTML = ALL_BADGES.map(function(b) {
        return '<div class="rounded-2xl p-3 text-center" style="background:' +
          (b.earned ? 'color-mix(in srgb,var(--primary) 12%,transparent);border:1px solid rgba(255,144,106,0.2)' : 'var(--bg-variant);opacity:0.4') + '">'
          + '<div class="text-3xl mb-1">' + b.icon + '</div>'
          + '<div class="text-xs font-black" style="color:' + (b.earned ? 'var(--text)' : 'var(--text-sub)') + '">' + b.name + '</div>'
          + '<div class="text-[10px] text-on-surface-variant mt-1">' + b.desc + '</div>'
          + (b.earned ? '<div style="font-size:9px;color:var(--primary);font-weight:800;margin-top:4px">EARNED</div>' : '')
          + '</div>';
      }).join('');
    }
  }

  // ── Rival — feels real by using your streak +-2 ──
  var rivalStreak = streak + 2;
  var rivalDiff = rivalStreak - streak;
  var rivalStreakEl = document.getElementById('rival-streak');
  var rivalDiffEl = document.getElementById('rival-diff');
  if (rivalStreakEl) rivalStreakEl.textContent = rivalStreak;
  if (rivalDiffEl) rivalDiffEl.innerHTML = rivalDiff > 0
    ? '<div class="font-bold" style="color:#ff716c">+' + rivalDiff + '</div><div class="text-xs text-on-surface-variant">ahead</div>'
    : '<div class="font-bold text-primary">+' + Math.abs(rivalDiff) + '</div><div class="text-xs text-on-surface-variant">behind</div>';

  // ── League — semi-real (based on your streak) ──
  var leagueNames = ['Aman', 'Priya', 'You', 'Rahul', 'Sara'];
  var leagueStreaks = [
    streak + 2,
    streak + 1,
    streak,
    Math.max(streak - 2, 0),
    Math.max(streak - 4, 0)
  ];

  var podium = document.getElementById('ach-league-podium');
  if (podium) {
    var podiumOrder = [1, 0, 2]; // 2nd, 1st, 3rd
    podium.innerHTML = podiumOrder.map(function(i) {
      var isYou = leagueNames[i] === 'You';
      return '<div class="text-center">'
        + '<div class="' + (i === 0 ? 'w-12 h-12' : 'w-10 h-10') + ' rounded-full ' + (isYou ? 'border-2 border-primary' : 'bg-surface-container-highest') + ' flex items-center justify-center font-bold mx-auto mb-1" style="' + (isYou ? 'color:var(--primary)' : '') + '">' + leagueNames[i][0] + '</div>'
        + '<div class="text-xs mt-1 ' + (isYou ? 'font-bold text-primary' : '') + '">' + leagueNames[i] + '</div>'
        + '<div class="text-xs">🔥 ' + leagueStreaks[i] + '</div>'
        + '</div>';
    }).join('');
  }

  var leagueList = document.getElementById('ach-league-list');
  if (leagueList) {
    leagueList.innerHTML = leagueNames.map(function(name, i) {
      var isYou = name === 'You';
      return '<div class="leader' + (isYou ? ' you' : '') + '">'
        + '<div class="flex items-center gap-3">'
        + '<div class="text-xs font-bold' + (isYou ? ' text-primary' : '') + '">#' + (i + 1) + '</div>'
        + '<div class="w-8 h-8 rounded-full ' + (isYou ? 'bg-primary text-white' : 'bg-surface-container-highest') + ' flex items-center justify-center font-bold">' + name[0] + '</div>'
        + '<div class="' + (isYou ? 'font-bold text-primary' : '') + '">' + name + '</div>'
        + '</div>'
        + '<div class="' + (isYou ? 'font-bold text-primary' : '') + '">🔥 ' + leagueStreaks[i] + '</div>'
        + '</div>';
    }).join('');
  }

  // ── Global Legends — fixed inspirational data ──
  var globalLegends = [
    { name: 'Sara',  level: 'Level 8', rank: '#1', bg: 'linear-gradient(180deg,rgba(255,144,106,.22),rgba(255,144,106,.05))', border: true  },
    { name: 'John',  level: 'Level 7', rank: '#2', bg: 'linear-gradient(180deg,rgba(201,201,201,.18),rgba(255,255,255,.05))', border: false },
    { name: 'Alex',  level: 'Level 6', rank: '#3', bg: 'linear-gradient(180deg,rgba(186,123,76,.18),rgba(255,255,255,.05))', border: false },
  ];
  var globalPodium = document.getElementById('ach-global-podium');
  if (globalPodium) {
    globalPodium.innerHTML = [globalLegends[1], globalLegends[0], globalLegends[2]].map(function(g) {
      var isFirst = g.rank === '#1';
      return '<div class="rounded-3xl p-4 text-center" style="background:' + g.bg + (g.border ? ';border:2px solid var(--primary)' : '') + '">'
        + '<div class="' + (isFirst ? 'w-14 h-14' : 'w-12 h-12') + ' rounded-full mx-auto mb-2 flex items-center justify-center font-black ' + (g.border ? 'text-primary' : '') + '" style="background:var(--bg-variant)">' + g.name[0] + '</div>'
        + '<div class="text-xs font-black' + (g.border ? ' text-primary' : '') + '">' + g.name + '</div>'
        + '<div class="text-[10px] text-on-surface-variant mt-1">' + g.level + '</div>'
        + '<div class="text-sm font-bold mt-2' + (g.border ? ' text-primary' : '') + '">' + g.rank + '</div>'
        + '</div>';
    }).join('');
  }

  // ── Motivational tip ──
  var motivateEl = document.getElementById('ach-motivate');
  if (motivateEl) {
    var tips = [
      'You are ' + (leagueStreaks[0] - streak) + ' streak days away from #1 in your league.',
      'Best streak: ' + bestStreak + ' days. Can you beat it this time?',
      'Every badge you earn is permanent proof of discipline.',
      streak >= 7 ? 'A 7+ day streak puts you in the top 20% of users.' : 'Hit 7 days to unlock your first badge and league rank.',
      'One more day of consistency. That\'s all it takes right now.'
    ];
    motivateEl.textContent = tips[new Date().getDay() % tips.length];
  }
}

// ============================================================
// WEEKLY AI REPORT
// ============================================================
async function loadAIWeeklyReport() {
  var el = document.getElementById('ai-report-text');
  if (!el) return;

  el.style.opacity = '0.4';
  el.textContent = 'Analysing your week...';

  var stats = getProgressStats();
  var habits = PM.habits;
  var history = PM.history;

  // Last 7 days avg
  var sevenTotal = 0;
  for (var i = 1; i <= 7; i++) {
    var d = new Date();
    d.setDate(d.getDate() - i);
    var entry = history[d.toDateString()];
    sevenTotal += entry ? entry.pct : 0;
  }
  var sevenAvg = Math.round(sevenTotal / 7);

  // Focus this week
  var sessions = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
  var today = new Date();
  var monday = new Date(today);
  monday.setDate(today.getDate() - ((today.getDay() + 6) % 7));
  monday.setHours(0,0,0,0);
  var weekMins = sessions
    .filter(function(s){ return new Date(s.timestamp) >= monday; })
    .reduce(function(a,s){ return a + (s.duration||0); }, 0);

  var habitNames = habits.map(function(h){ return h.name; }).join(', ');

  var prompt = 'You are a personal performance coach. Write a SHORT (3-4 sentences) weekly review. '
    + 'Be direct, data-driven, honest but encouraging. '
    + 'Data: 7-day avg completion=' + sevenAvg + '%, '
    + 'current streak=' + stats.currentStreak + ' days, '
    + 'best streak=' + stats.bestStreak + ' days, '
    + 'focus time this week=' + Math.round(weekMins/60*10)/10 + 'h, '
    + 'habits tracked: ' + habitNames + '. '
    + 'No bullet points. No emojis. Speak directly. End with one specific action for next week.';

  try {
    var res = await fetch(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=' + AI_QUOTE_KEY,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: { maxOutputTokens: 180, temperature: 0.75 }
        })
      }
    );
    var data = await res.json();
    var text = data.candidates?.[0]?.content?.parts?.[0]?.text?.trim()
      || 'Solid week. Keep the streak alive and target your weakest habit first each morning next week.';
    el.textContent = text;
    el.style.opacity = '1';
  } catch(e) {
    el.textContent = 'Consistency compounds. Every week you show up, you\'re building the version of yourself you\'re working toward.';
    el.style.opacity = '1';
  }
}

// ============================================================
// PROFILE SCREEN
// ============================================================
function renderProfile() {
  // ── Settings quote ──
  var SETTINGS_QUOTES = [
    'Self-control is strength. Right thought is mastery.',
    'Knowing yourself is the beginning of all wisdom.',
    'Configure your settings for success, then execute.',
    'Control your mind or it will control you.',
    'Your profile is a reflection of your discipline.',
    'Personal growth begins with self-honesty and clean systems.',
    'Optimize your routine, optimize your life.',
    'Invest in yourself. It pays the best interest.'
  ];
  var sqEl = document.getElementById('settings-quote-text');
  if (sqEl) {
    var sqIdx = new Date().getDate() % SETTINGS_QUOTES.length;
    sqEl.textContent = '“' + SETTINGS_QUOTES[sqIdx] + '”';
  }

  var stats = getProgressStats();
  var habits = PM.habits;

  // Streak + level badge
  var LEVELS = [7,14,21,30,45,60,90];
  var level = 1;
  for (var i = 0; i < LEVELS.length; i++) {
    if (stats.currentStreak >= LEVELS[i]) level = i + 2;
  }

  // Monthly avg
  var history = PM.history;
  var monthTotal = 0;
  for (var j = 1; j <= 30; j++) {
    var d = new Date();
    d.setDate(d.getDate() - j);
    var entry = history[d.toDateString()];
    monthTotal += entry ? entry.pct : 0;
  }
  var monthAvg = Math.round(monthTotal / 30);

  // Focus hours total
  var sessions = JSON.parse(localStorage.getItem('pm-focus-sessions') || '[]');
  var totalMins = sessions.reduce(function(a,s){ return a + (s.duration||0); }, 0);

  // Avatar initials from name
  var name = localStorage.getItem('pm-profile-name') || 'PeakMomentum User';
  var initials = name.split(' ').map(function(w){ return w[0]; }).join('').toUpperCase().slice(0,2);

  var avatarEl = document.getElementById('profile-avatar');
  var nameEl = document.getElementById('profile-name-display');
  var levelBadgeEl = document.getElementById('profile-level-badge');
  var streakBadgeEl = document.getElementById('profile-streak-badge');
  var streakStatEl = document.getElementById('profile-stat-streak');
  var monthlyStatEl = document.getElementById('profile-stat-monthly');
  var focusStatEl = document.getElementById('profile-stat-focus');

  if (avatarEl) avatarEl.textContent = initials;
  if (nameEl) nameEl.textContent = name;
  if (levelBadgeEl) levelBadgeEl.textContent = 'Level ' + level;
  if (streakBadgeEl) streakBadgeEl.textContent = stats.currentStreak + '🔥';
  if (streakStatEl) streakStatEl.textContent = stats.currentStreak;
  if (monthlyStatEl) monthlyStatEl.textContent = monthAvg + '%';
  if (focusStatEl) focusStatEl.textContent = (totalMins / 60).toFixed(1) + 'h';

  // Load saved API key status
  var savedKey = localStorage.getItem('pm-gemini-key');
  var keyInput = document.getElementById('gemini-key-input');
  var keyStatus = document.getElementById('gemini-key-status');
  if (savedKey && keyInput) keyInput.value = savedKey;
  if (keyStatus) keyStatus.textContent = savedKey ? '✓ API key saved — AI features active' : 'No key saved yet';
  if (keyStatus) keyStatus.style.color = savedKey ? '#22c55e' : 'var(--text-sub)';

  // Load shield & general settings values
  var curSettings = PM.settings;
  var dd = document.getElementById('default-delay-val');
  var ds = document.getElementById('default-session-val');
  if (dd) dd.textContent = (curSettings['default-delay'] || 10) + ' s';
  if (ds) ds.textContent = (curSettings['default-session'] || 5) + ' m';
  var nt = document.getElementById('notif-tog');
  if (nt) nt.classList.toggle('on', !!curSettings['notifications']);
  var langEl = document.getElementById('settings-language-val');
  if (langEl) langEl.innerHTML = (curSettings['language'] || 'English') + ' <span class="material-symbols-outlined text-base">chevron_right</span>';
  renderTracking();
}

function editProfileName() {
  var name = prompt('Enter your name:', localStorage.getItem('pm-profile-name') || '');
  if (name && name.trim()) {
    localStorage.setItem('pm-profile-name', name.trim());
    renderProfile();
  }
}

function saveGeminiKey() {
  var input = document.getElementById('gemini-key-input');
  var status = document.getElementById('gemini-key-status');
  if (!input) return;
  var key = input.value.trim();
  if (!key) return;
  localStorage.setItem('pm-gemini-key', key);
  AI_QUOTE_KEY = key;
  if (status) {
    status.textContent = '✓ API key saved — AI features active';
    status.style.color = '#22c55e';
  }
}

// ============================================================
// INIT
// ============================================================
function initApp() {
  // Load saved Gemini key
  var savedKey = localStorage.getItem('pm-gemini-key');
  if (savedKey) AI_QUOTE_KEY = savedKey;

  dailyReset();
  renderHabits();
  var fab = document.getElementById('add-fab');
  if (fab) fab.style.display = 'flex';
  renderStepsPreview(3);
  renderFocusStats();
  renderAchievements();
  loadAIQuote();
  maybeShowCheckin();
  maybeShowWeeklyReview();
  renderProgress();
  renderTracking();
  TRACK.render();
  initAddHabit();
  initSettings();
  initCollapsingNav();
  checkLimit();
  renderFreezeBar();
  renderProfile();
}

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', initApp);
} else {
  initApp();
}

// ============================================================
// TOAST HELPER
// ============================================================
function showToast(msg) {
  var existing = document.getElementById('pm-toast');
  if (existing) existing.remove();
  var toast = document.createElement('div');
  toast.id = 'pm-toast';
  toast.style.cssText = 'position:fixed;bottom:90px;left:50%;transform:translateX(-50%);background:var(--primary);color:var(--primary-dark);padding:12px 20px;border-radius:14px;font-weight:900;font-size:13px;z-index:9999;box-shadow:0 8px 24px rgba(0,0,0,0.4);white-space:nowrap;transition:opacity .5s;';
  toast.textContent = msg;
  document.body.appendChild(toast);
  setTimeout(function(){ toast.style.opacity = '0'; }, 2500);
  setTimeout(function(){ toast.remove(); }, 3000);
}

// ============================================================
// EMOJI PICKER & PROGRESS STEPS
// ============================================================
var EMOJI_KEYWORDS = {
  'run|jog|walk|steps|cardio': ['🏃','👟'],
  'gym|lift|weight|muscle|strength|workout|exercise': ['🏋️','💪','⚡'],
  'swim|pool|water sport': ['🏊'],
  'cycle|bike|cycling|ride': ['🚴'],
  'yoga|stretch|flexibility|pilates': ['🧘'],
  'water|hydrat|drink': ['💧'],
  'sleep|rest|bed|nap': ['😴'],
  'eat|food|diet|meal|nutrition|veg': ['🥗'],
  'meditat|mindful|calm|peace|breathe': ['🧘'],
  'read|book|study|learn': ['📖','📝'],
  'code|program|dev|software|app': ['💻'],
  'write|journal|diary|blog': ['📝'],
  'focus|work|deep|productive|task': ['🔥','⚡','🎯'],
  'money|finance|save|invest|budget': ['💰'],
  'music|guitar|piano|sing|practice': ['🎵'],
  'vitamin|medicine|supplement|pill': ['💊'],
  'gratitude|thankful|positive': ['🌟','❤️']
};

function autoSuggestEmoji() {
  var nameEl = document.getElementById('new-habit-name');
  var name = nameEl ? nameEl.value.toLowerCase() : '';
  if (!name) { showToast('Type habit name first!'); return; }
  var suggestions = [];
  Object.keys(EMOJI_KEYWORDS).forEach(function(pattern) {
    if (new RegExp(pattern, 'i').test(name)) suggestions = suggestions.concat(EMOJI_KEYWORDS[pattern]);
  });
  if (suggestions.length > 0) {
    pickEmoji(suggestions[0]);
  } else {
    var catChip = document.querySelector('#s-add .cat-chip.on');
    var cat = catChip ? catChip.textContent.trim() : 'Productivity';
    var catEmojis = { Productivity:'🔥', Wellness:'💧', Mindset:'🧠', Fitness:'🏃', Mindfulness:'🧘' };
    pickEmoji(catEmojis[cat] || '🔥');
  }
}

function onHabitNameInput() {
  clearTimeout(window._emojiDebounce);
  window._emojiDebounce = setTimeout(function() {
    var nameEl = document.getElementById('new-habit-name');
    if (!nameEl || nameEl.value.length < 3) return;
    var name = nameEl.value.toLowerCase();
    var suggestions = [];
    Object.keys(EMOJI_KEYWORDS).forEach(function(pattern) {
      if (new RegExp(pattern, 'i').test(name)) suggestions = suggestions.concat(EMOJI_KEYWORDS[pattern]);
    });
    if (suggestions.length > 0) pickEmoji(suggestions[0], true);
  }, 400);
}

function pickEmoji(emoji, silent) {
  var preview = document.getElementById('selected-emoji-preview');
  var input = document.getElementById('selected-emoji');
  if (preview) preview.textContent = emoji;
  if (input) input.value = emoji;
  var grid = document.getElementById('emoji-picker-grid');
  if (grid) grid.style.display = 'none';
  if (!silent) showToast('Emoji set to ' + emoji);
}

function toggleEmojiPicker() {
  var grid = document.getElementById('emoji-picker-grid');
  if (!grid) return;
  grid.style.display = grid.style.display === 'none' ? 'block' : 'none';
}

var selectedSteps = 3;
function selectSteps(n, btn) {
  selectedSteps = n;
  document.querySelectorAll('.steps-chip').forEach(function(c){ c.classList.remove('on'); });
  if (btn) btn.classList.add('on');
  renderStepsPreview(n);
}

function renderStepsPreview(n) {
  var p = document.getElementById('steps-preview');
  if (!p) return;
  p.innerHTML = '';
  for (var i = 0; i < n; i++) {
    var dot = document.createElement('div');
    dot.style.cssText = 'width:20px;height:20px;border-radius:50%;background:var(--bg-variant);border:2px solid var(--primary);';
    p.appendChild(dot);
  }
}

// ============================================================
// SHIELD APP SETTINGS SHEET
// ============================================================
var currentShieldApp = null;
var shieldSettings = { opens: 4, delay: 10, session: 5, hardlock: false };

function openShieldSheet(appName, appIcon) {
  currentShieldApp = appName;
  var saved = JSON.parse(localStorage.getItem('pm-shield-' + appName) || 'null');
  shieldSettings = saved || { opens: 4, delay: 10, session: 5, hardlock: false };

  document.getElementById('shield-app-name').textContent = appName;
  document.getElementById('shield-app-icon').textContent = appIcon || '📱';
  document.getElementById('shield-opens-val').textContent = shieldSettings.opens;
  document.getElementById('shield-delay-val').textContent = shieldSettings.delay;
  document.getElementById('shield-session-val').textContent = shieldSettings.session;
  updateSessionDesc();
  var hl = document.getElementById('shield-hardlock-tog');
  if (hl) hl.classList.toggle('on', !!shieldSettings.hardlock);

  document.getElementById('shield-overlay').style.display = 'block';
  setTimeout(function(){ document.getElementById('shield-sheet').style.transform = 'translateY(0)'; }, 10);
}

function closeShieldSheet() {
  document.getElementById('shield-sheet').style.transform = 'translateY(100%)';
  setTimeout(function(){ document.getElementById('shield-overlay').style.display = 'none'; }, 300);
}

function shieldStep(key, delta) {
  var mins = { opens: [1,20], delay: [0,120], session: [1,120] };
  var range = mins[key] || [0,100];
  if (key === 'opens') shieldSettings.opens = Math.max(range[0], Math.min(range[1], shieldSettings.opens + delta));
  if (key === 'delay') shieldSettings.delay = Math.max(range[0], Math.min(range[1], shieldSettings.delay + delta));
  if (key === 'session') shieldSettings.session = Math.max(range[0], Math.min(range[1], shieldSettings.session + delta));
  document.getElementById('shield-opens-val').textContent = shieldSettings.opens;
  document.getElementById('shield-delay-val').textContent = shieldSettings.delay;
  document.getElementById('shield-session-val').textContent = shieldSettings.session;
  updateSessionDesc();
}

function updateSessionDesc() {
  var el = document.getElementById('shield-session-desc');
  if (el) el.textContent = 'After you open this app, the shield will reappear after ' + shieldSettings.session + ' minute(s).';
}

function toggleHardLock() {
  shieldSettings.hardlock = !shieldSettings.hardlock;
  var hl = document.getElementById('shield-hardlock-tog');
  if (hl) hl.classList.toggle('on', !!shieldSettings.hardlock);
}

function saveShieldSettings() {
  if (!currentShieldApp) return;
  localStorage.setItem('pm-shield-' + currentShieldApp, JSON.stringify(shieldSettings));
  closeShieldSheet();
  showToast('Shield settings saved for ' + currentShieldApp);
}

function removeShieldApp() {
  if (!currentShieldApp) return;
  if (!confirm('Remove protection from ' + currentShieldApp + '?')) return;
  localStorage.removeItem('pm-shield-' + currentShieldApp);
  closeShieldSheet();
  showToast('Protection removed from ' + currentShieldApp);
}

// ============================================================
// EXTRA SETTINGS HELPERS
// ============================================================
function settingStep(key, delta, min, max) {
  var s = PM.settings;
  var current = Number(s[key] || (key === 'default-delay' ? 10 : 5));
  current = Math.max(min, Math.min(max, current + delta));
  s[key] = current;
  PM.settings = s;
  var suffix = key === 'default-delay' ? ' s' : ' m';
  var el = document.getElementById(key + '-val');
  if (el) el.textContent = current + suffix;
}

function toggleNotifications(btn) {
  var isOn = btn.classList.contains('on');
  if (isOn && 'Notification' in window) {
    Notification.requestPermission().then(function(p) {
      if (p === 'granted') showToast('Notifications enabled');
      else { btn.classList.remove('on'); showToast('Notifications blocked by browser'); }
    });
  }
  var s = PM.settings;
  s['notifications'] = isOn;
  PM.settings = s;
}

function showLanguagePicker() {
  var langs = ['English','Hindi','Spanish','French','German','Arabic','Portuguese'];
  var current = PM.settings['language'] || 'English';
  var modal = document.createElement('div');
  modal.style.cssText = 'position:fixed;inset:0;z-index:500;background:rgba(0,0,0,0.7);display:flex;align-items:flex-end;justify-content:center;';
  var sheet = document.createElement('div');
  sheet.style.cssText = 'width:100%;max-width:480px;background:var(--bg-card);border-radius:28px 28px 0 0;padding:24px;';
  var header = document.createElement('div');
  header.innerHTML = '<div style="width:40px;height:4px;background:var(--bg-variant);border-radius:2px;margin:0 auto 16px"></div><div style="font-family:Epilogue,sans-serif;font-size:18px;font-weight:900;margin-bottom:16px;">Select Language</div>';
  sheet.appendChild(header);
  langs.forEach(function(l) {
    var isActive = l === current;
    var btn = document.createElement('button');
    btn.textContent = l + (isActive ? ' ✓' : '');
    btn.style.cssText = 'width:100%;padding:14px 16px;border-radius:14px;border:none;cursor:pointer;text-align:left;font-weight:700;font-size:14px;margin-bottom:8px;background:' + (isActive ? 'var(--primary)' : 'var(--bg-variant)') + ';color:' + (isActive ? 'var(--primary-dark)' : 'var(--text)') + ';';
    btn.addEventListener('click', function() { setLanguage(l, modal); });
    sheet.appendChild(btn);
  });
  modal.appendChild(sheet);
  modal.addEventListener('click', function(e){ if(e.target === modal) modal.remove(); });
  document.body.appendChild(modal);
}

function setLanguage(lang, modal) {
  var s = PM.settings;
  s['language'] = lang;
  PM.settings = s;
  var langEl = document.getElementById('settings-language-val');
  if (langEl) langEl.innerHTML = lang + ' <span class="material-symbols-outlined text-base">chevron_right</span>';
  showToast('Language set to ' + lang);
  if (modal) modal.remove();
}

function exportData() {
  var data = {
    habits: PM.habits,
    history: PM.history,
    focusSessions: PM.focusSessions,
    achievements: PM.achievements,
    settings: PM.settings,
    exportedAt: new Date().toISOString()
  };
  var blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
  var url = URL.createObjectURL(blob);
  var a = document.createElement('a');
  a.href = url; a.download = 'PeakMomentum_data.json';
  a.click(); URL.revokeObjectURL(url);
  showToast('Data exported!');
}

async function syncWithBackend() {
  try {
    var res = await fetch('/api/habits', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(PM.habits)
    });
    if (res.ok) {
      showToast('☁️ Synced habits with Flutter & Backend!');
    } else {
      showToast('⚠️ Sync error');
    }
  } catch (err) {
    showToast('⚠️ Sync server offline');
  }
}

if ('serviceWorker' in navigator) { navigator.serviceWorker.register('/sw.js'); }
