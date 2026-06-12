
HEAD = """<!DOCTYPE html>
<html class="dark" lang="en">
<head>
<meta charset="utf-8"/>
<meta name="viewport" content="width=device-width,initial-scale=1.0,maximum-scale=1.0"/>
<title>PeakMomentum</title>
<script src="https://cdn.tailwindcss.com?plugins=forms,container-queries"></script>
<link href="https://fonts.googleapis.com/css2?family=Epilogue:wght@400;700;800;900&family=Manrope:wght@400;500;600;700&display=swap" rel="stylesheet"/>
<link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&display=swap" rel="stylesheet"/>
<script id="tw">tailwind.config={darkMode:"class",theme:{extend:{colors:{"primary":"#ff906a","primary-container":"#ff7949","on-primary":"#591700","secondary":"#fc7d75","on-secondary":"#530006","tertiary":"#f5b2ff","on-tertiary":"#68207b","surface":"#0e0e0e","surface-container-lowest":"#000000","surface-container-low":"#131313","surface-container":"#1a1a1a","surface-container-high":"#20201f","surface-container-highest":"#262626","surface-variant":"#262626","on-surface":"#fff","on-surface-variant":"#adaaaa","outline":"#767575","outline-variant":"#484847","background":"#0e0e0e"},fontFamily:{headline:["Epilogue"],body:["Manrope"],label:["Manrope"]}}}}</script>
<style>
.material-symbols-outlined{font-variation-settings:'FILL' 0,'wght' 400,'GRAD' 0,'opsz' 24}
body{font-family:Manrope,sans-serif;background:#0e0e0e;color:#fff;overflow:hidden;height:100dvh}
.hf{font-family:Epilogue,sans-serif}
.screen{display:none;position:absolute;top:72px;left:0;right:0;bottom:72px;overflow-y:auto;-webkit-overflow-scrolling:touch;padding:20px 20px 20px}
.screen.active{display:block}
.blade{height:8px;border-radius:99px;background:#262626;overflow:hidden}
.bf{height:100%;border-radius:99px;background:linear-gradient(90deg,#ff906a,#fc7d75);box-shadow:0 0 10px rgba(255,144,106,.35)}
.card{background:#1a1a1a;border-radius:24px;padding:20px;margin-bottom:14px}
.chip{background:#262626;border-radius:10px;padding:6px 16px;font-size:12px;font-weight:700;cursor:pointer;border:none;color:#adaaaa;transition:all .2s}
.chip.on{background:#ff906a;color:#591700}
.tog{width:44px;height:24px;background:#262626;border-radius:12px;position:relative;cursor:pointer;transition:background .2s;border:none;display:inline-block;vertical-align:middle;flex-shrink:0}
.tog.on{background:#ff906a}
.tog::after{content:'';width:18px;height:18px;background:#fff;border-radius:50%;position:absolute;top:3px;left:3px;transition:left .2s}
.tog.on::after{left:23px}
.heat-cell{aspect-ratio:1/1;border-radius:5px;transition:transform .15s}
.heat-cell:hover{transform:scale(1.2)}
.fab{position:fixed;bottom:84px;right:18px;width:56px;height:56px;border-radius:16px;background:#ff906a;color:#591700;border:none;display:flex;align-items:center;justify-content:center;cursor:pointer;box-shadow:0 8px 28px rgba(255,144,106,.45);z-index:45}
@keyframes breathe{0%{transform:scale(1);opacity:.6}50%{transform:scale(1.4);opacity:1}100%{transform:scale(1);opacity:.6}}
.breathe-ring{animation:breathe 8s ease-in-out infinite}
.nav-a{color:#adaaaa;background-color:transparent;border:none;}
.nav-a.active{color:#ff906a;background-color:var(--nav-active-bg,#262626);}
</style>
</head>
<body class="bg-surface text-on-surface">
<div style="position:relative;height:100dvh">
"""

HEADER = """<header class="fixed top-0 w-full z-50 bg-[#0e0e0e]/80 backdrop-blur-xl flex justify-between items-center px-6 py-4 shadow-[0_0_20px_rgba(255,144,106,0.08)]">
  <div class="flex items-center gap-2">
    <span class="material-symbols-outlined text-primary">bolt</span>
    <h1 class="text-xl font-black text-primary tracking-[0.2em] hf uppercase">PEAKMOMENTUM</h1>
  </div>
  <div class="flex items-center gap-2">
    <button onclick="navigate('add')" class="w-9 h-9 rounded-xl bg-surface-container flex items-center justify-center border-none cursor-pointer text-primary">
      <span class="material-symbols-outlined text-[20px]">add</span>
    </button>
    <div class="w-9 h-9 rounded-full bg-surface-container-highest flex items-center justify-center text-xs font-black text-primary hf">PM</div>
  </div>
</header>
"""

NAV_ITEMS = [
    ("habits","event_repeat","Habits"),
    ("performance","insights","Stats"),
    ("focus","timer","Focus"),
    ("shield","security","Shield"),
    ("settings","settings","More"),
]

def nav(active):
    parts = ['<nav class="fixed bottom-0 left-0 w-full z-50 flex justify-around items-center px-4 pb-6 pt-3 bg-[#1a1a1a]/90 backdrop-blur-2xl rounded-t-[28px] shadow-[0_-10px_40px_rgba(0,0,0,0.5)]">']
    for id_,icon,label in NAV_ITEMS:
        base = 'flex flex-col items-center justify-center gap-1 px-3 py-2 rounded-xl cursor-pointer text-[9px] font-bold tracking-widest uppercase transition-all duration-200'
        active_cls = ' active' if id_ == active else ''
        parts.append(f'<button class="nav-a {base}{active_cls}" data-screen="{id_}" onclick="navigate(\'{id_}\')">' 
                     f'<span class="material-symbols-outlined text-[22px]">{icon}</span>{label}</button>')
    parts.append('</nav>')
    return '\n'.join(parts)

SCREENS = {}

SCREENS['habits'] = """<div id="s-habits" class="screen active">
  <div class="mb-6">
    <p class="text-on-surface-variant font-bold uppercase tracking-widest text-xs mb-1">Thursday, Apr 10</p>
    <h2 class="hf text-5xl font-black tracking-tighter">Today's<br/><span class="text-primary">Momentum</span></h2>
    <p class="text-on-surface-variant text-sm mt-2">4 habits remaining · <span class="text-primary font-bold">12-day streak 🔥</span></p>
  </div>
  <!-- week strip -->
  <div class="flex gap-2 overflow-x-auto pb-1 mb-5 scrollbar-none">
    {WEEK}
  </div>
  <!-- stats row -->
  <div class="grid grid-cols-3 gap-3 mb-6">
    <div class="card text-center py-3"><div class="hf text-3xl font-black text-primary">84<span class="text-base">%</span></div><div class="text-[10px] text-on-surface-variant font-bold uppercase tracking-wider mt-1">Monthly</div></div>
    <div class="card text-center py-3"><div class="hf text-3xl font-black text-secondary">12</div><div class="text-[10px] text-on-surface-variant font-bold uppercase tracking-wider mt-1">Streak</div></div>
    <div class="card text-center py-3"><div class="hf text-3xl font-black text-tertiary">3<span class="text-base">/7</span></div><div class="text-[10px] text-on-surface-variant font-bold uppercase tracking-wider mt-1">Done</div></div>
  </div>
  <!-- habits -->
  {HABIT_CARDS}
</div>"""

WEEKS = ''.join([
    f'<div class="flex flex-col items-center gap-1 flex-shrink-0"><span class="text-[9px] font-black text-on-surface-variant uppercase tracking-wider">{d}</span>'
    f'<div class="w-9 h-9 rounded-full flex items-center justify-center font-bold text-sm {s}">{n}</div></div>'
    for d,n,s in [
        ("Mon","7","bg-primary text-on-primary"),
        ("Tue","8","bg-primary text-on-primary"),
        ("Wed","9","bg-primary text-on-primary"),
        ("Thu","10","bg-surface-container-highest text-primary border border-primary"),
        ("Fri","11","bg-surface-container text-on-surface-variant"),
        ("Sat","12","bg-surface-container text-on-surface-variant"),
        ("Sun","13","bg-surface-container text-on-surface-variant"),
    ]
])

HABITS = [
    ("🔥","Productivity","Deep Work Session","Goal: 60 mins focus","75","text-primary","check","45/60 MIN"),
    ("💧","Wellness","Hydrate Well","Goal: 2.5 Liters","40","text-tertiary","add","1.0/2.5 L"),
    ("📖","Mindset","Evening Reading","Goal: 20 Pages","0","text-secondary","play_arrow","0/20 PGS"),
    ("🏃","Fitness","Morning Run","Goal: 5 km","100","text-primary","check","DONE ✓"),
    ("🧘","Mindfulness","Meditation","Goal: 10 mins","0","text-tertiary","play_arrow","0/10 MIN"),
]

HABIT_CARDS = ''
for emoji,cat,name,goal,pct,cat_cls,icon,stat in HABITS:
    btn_bg = "bg-primary" if icon=="check" else "bg-surface-variant"
    btn_icon_cls = "text-on-primary" if icon=="check" else "text-primary"
    HABIT_CARDS += f"""<div class="card" style="margin-bottom:14px">
  <div class="flex justify-between items-start mb-4">
    <div><div class="text-[10px] font-black uppercase tracking-[.15em] {cat_cls} mb-1">{emoji} {cat}</div>
      <div class="hf text-2xl font-black tracking-tight">{name}</div>
      <div class="text-on-surface-variant text-xs mt-1">{goal}</div></div>
    <button class="w-11 h-11 rounded-[14px] {btn_bg} border-none flex items-center justify-center cursor-pointer flex-shrink-0">
      <span class="material-symbols-outlined {btn_icon_cls} text-[20px]">{icon}</span></button>
  </div>
  <div class="blade mb-3"><div class="bf" style="width:{pct}%"></div></div>
  <div class="flex justify-between items-center">
    <div class="flex gap-1">{('<div class="w-6 h-6 rounded-full bg-primary flex items-center justify-center"><span class="material-symbols-outlined text-on-primary" style="font-size:12px">check</span></div>'*(int(pct)//25))+('<div class="w-6 h-6 rounded-full bg-surface-variant"></div>'*(4-int(pct)//25))}</div>
    <span class="text-[11px] font-bold {'text-primary' if int(pct)==100 else 'text-on-surface-variant'}">{stat}</span>
  </div>
</div>"""

SCREENS['habits'] = SCREENS['habits'].replace('{WEEK}', WEEKS).replace('{HABIT_CARDS}', HABIT_CARDS)

SCREENS['performance'] = """<div id="s-performance" class="screen">
  <p class="text-on-surface-variant font-bold uppercase tracking-widest text-xs mb-1">Performance Analysis / Apr 2025</p>
  <h2 class="hf text-5xl font-black tracking-tighter mb-5">Momentum</h2>
  <!-- tabs -->
  <div class="flex gap-1 mb-5 bg-surface-container-low p-1 rounded-xl w-fit">
    <button id="tab-hm" class="px-6 py-2 rounded-lg bg-surface-container-highest text-primary font-bold text-sm tracking-wide transition-all" onclick="switchTab('hm')">Heatmap</button>
    <button id="tab-st" class="px-6 py-2 rounded-lg text-on-surface-variant font-bold text-sm tracking-wide transition-all" onclick="switchTab('st')">Stats</button>
  </div>
  <!-- heatmap -->
  <div id="v-hm">
    <div class="card mb-4">
      <div class="flex justify-between items-center mb-3">
        <div><div class="hf text-lg font-black">Activity Density</div><div class="text-on-surface-variant text-xs">Monthly Consistency Grid</div></div>
        <div class="flex gap-1 items-center text-[9px] text-on-surface-variant font-black uppercase">LESS
          <div class="w-2.5 h-2.5 rounded-sm bg-surface-variant ml-1"></div>
          <div class="w-2.5 h-2.5 rounded-sm" style="background:rgba(255,144,106,.3)"></div>
          <div class="w-2.5 h-2.5 rounded-sm" style="background:rgba(255,144,106,.6)"></div>
          <div class="w-2.5 h-2.5 rounded-sm bg-primary"></div>MORE
        </div>
      </div>
      <div class="grid grid-cols-7 gap-1.5 mb-2">
        <div class="text-center text-[9px] text-on-surface-variant font-black">MON</div>
        <div class="text-center text-[9px] text-on-surface-variant font-black">TUE</div>
        <div class="text-center text-[9px] text-on-surface-variant font-black">WED</div>
        <div class="text-center text-[9px] text-on-surface-variant font-black">THU</div>
        <div class="text-center text-[9px] text-on-surface-variant font-black">FRI</div>
        <div class="text-center text-[9px] text-on-surface-variant font-black">SAT</div>
        <div class="text-center text-[9px] text-on-surface-variant font-black">SUN</div>
      </div>
      <div id="heatmap" class="grid grid-cols-7 gap-1.5"></div>
    </div>
    <div class="grid grid-cols-2 gap-3 mb-4">
      <div class="card text-center"><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mb-2">Monthly</div><div class="hf text-5xl font-black text-primary">84<span class="text-xl">%</span></div><div class="text-xs text-on-surface-variant mt-1">Completion</div></div>
      <div class="card text-center"><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mb-2">Best Streak</div><div class="hf text-5xl font-black text-tertiary">12</div><div class="text-xs text-on-surface-variant mt-1">Days +3 last mo.</div></div>
    </div>
    <div class="card relative overflow-hidden">
      <div style="position:absolute;right:-40px;bottom:-40px;width:160px;height:160px;background:rgba(255,144,106,.08);border-radius:50%;filter:blur(40px)"></div>
      <div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mb-1">Focus Hours</div>
      <div class="text-on-surface-variant text-xs mb-3">Deep focus sessions increased significantly this cycle.</div>
      <div class="hf text-6xl font-black text-on-surface tracking-tighter">142.5<span class="text-2xl text-on-surface-variant">h</span></div>
      <div class="blade mt-3"><div class="bf" style="width:89%"></div></div>
      <div class="flex justify-between mt-2"><span class="text-[11px] text-primary font-bold">Active Production</span><span class="text-[11px] text-on-surface-variant">Goal: 160h</span></div>
    </div>
  </div>
  <!-- stats -->
  <div id="v-st" style="display:none">
    <div class="card mb-3"><div class="hf text-lg font-black mb-4">Category Breakdown</div>
      <div class="flex flex-col gap-3">
        <div><div class="flex justify-between mb-1"><span class="text-sm font-bold text-primary">Productivity</span><span class="text-sm font-black">92%</span></div><div class="blade"><div class="bf" style="width:92%"></div></div></div>
        <div><div class="flex justify-between mb-1"><span class="text-sm font-bold text-tertiary">Wellness</span><span class="text-sm font-black">78%</span></div><div class="blade"><div class="bf" style="width:78%;background:linear-gradient(90deg,#f5b2ff,#fc7d75)"></div></div></div>
        <div><div class="flex justify-between mb-1"><span class="text-sm font-bold text-secondary">Mindset</span><span class="text-sm font-black">65%</span></div><div class="blade"><div class="bf" style="width:65%;background:linear-gradient(90deg,#fc7d75,#ff906a)"></div></div></div>
        <div><div class="flex justify-between mb-1"><span class="text-sm font-bold text-primary">Fitness</span><span class="text-sm font-black">88%</span></div><div class="blade"><div class="bf" style="width:88%"></div></div></div>
      </div>
    </div>
    <div class="grid grid-cols-2 gap-3 mb-3">
      <div class="card text-center"><span class="material-symbols-outlined text-primary text-4xl">bolt</span><div class="hf text-4xl font-black text-primary mt-1">94<span class="text-sm text-on-surface-variant">%</span></div><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mt-1">Focus Score</div></div>
      <div class="card text-center"><span class="material-symbols-outlined text-tertiary text-4xl">military_tech</span><div class="hf text-4xl font-black text-tertiary mt-1">Top 1%</div><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mt-1">Global Rank</div></div>
    </div>
    <div class="card"><div class="hf text-lg font-black mb-1">Consistency Score</div><div class="text-xs text-on-surface-variant mb-3">Elite state achieved</div><div class="flex items-baseline gap-2"><span class="hf text-6xl font-black text-primary">9.4</span><span class="text-on-surface-variant text-xl">/10</span><span class="bg-primary/20 text-primary rounded-lg px-2 py-1 text-xs font-black ml-2">ELITE</span></div></div>
  </div>
</div>"""

SCREENS['focus'] = """<div id="s-focus" class="screen">
  <div class="flex items-center gap-2 mb-1"><span class="material-symbols-outlined text-primary">lock</span><p class="text-on-surface-variant font-bold uppercase tracking-widest text-xs">Focus Mode Active</p></div>
  <h2 class="hf text-5xl font-black tracking-tighter mb-6">Focus<br/><span class="text-primary">Timer</span></h2>
  <!-- timer display -->
  <div class="card text-center mb-4 relative overflow-hidden">
    <div style="position:absolute;top:50%;left:50%;transform:translate(-50%,-50%);width:260px;height:260px;border-radius:50%;background:rgba(255,144,106,0.06);filter:blur(30px)"></div>
    <div class="text-[10px] text-on-surface-variant font-black uppercase tracking-widest mb-4">Deep Work Session</div>
    <div id="timer-display" class="hf font-black text-7xl tracking-tighter text-on-surface" style="letter-spacing:-3px">25:00</div>
    <div class="text-[10px] text-primary font-black uppercase tracking-widest mt-3">PEAK FOCUS</div>
    <!-- progress ring -->
    <div class="mt-4 blade"><div class="bf" id="timer-bar" style="width:100%"></div></div>
  </div>
  <!-- controls -->
  <div class="flex gap-3 mb-4">
    <button id="focus-btn" onclick="toggleFocus()" class="flex-1 py-4 rounded-2xl bg-primary text-on-primary font-black text-base border-none cursor-pointer tracking-wide">START SESSION</button>
    <button onclick="resetFocus()" class="w-14 rounded-2xl bg-surface-container font-black border-none cursor-pointer text-on-surface-variant flex items-center justify-center"><span class="material-symbols-outlined">replay</span></button>
  </div>
  <!-- session options -->
  <div class="card mb-4"><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mb-3">Session Length</div>
    <div class="flex gap-2">
      <button class="chip on" onclick="setTimer(25,this)">25 min</button>
      <button class="chip" onclick="setTimer(45,this)">45 min</button>
      <button class="chip" onclick="setTimer(60,this)">60 min</button>
      <button class="chip" onclick="setTimer(90,this)">90 min</button>
    </div>
  </div>
  <!-- today stats -->
  <div class="grid grid-cols-3 gap-3">
    <div class="card text-center py-3"><div class="hf text-2xl font-black text-primary">3</div><div class="text-[9px] text-on-surface-variant font-black uppercase tracking-wider mt-1">Sessions</div></div>
    <div class="card text-center py-3"><div class="hf text-2xl font-black text-secondary">75<span class="text-sm">m</span></div><div class="text-[9px] text-on-surface-variant font-black uppercase tracking-wider mt-1">Focused</div></div>
    <div class="card text-center py-3"><div class="hf text-2xl font-black text-tertiary">0</div><div class="text-[9px] text-on-surface-variant font-black uppercase tracking-wider mt-1">Breaks</div></div>
  </div>
</div>"""

SCREENS['shield'] = """<div id="s-shield" class="screen">
  <div class="flex items-center gap-2 mb-1"><span class="material-symbols-outlined text-primary">security</span><p class="text-on-surface-variant font-bold uppercase tracking-widest text-xs">Screen Time Control</p></div>
  <h2 class="hf text-5xl font-black tracking-tighter mb-5">Shield<br/><span class="text-primary">Status</span></h2>
  <!-- today summary -->
  <div class="card mb-4 relative overflow-hidden">
    <div style="position:absolute;right:-20px;top:-20px;width:120px;height:120px;border-radius:50%;background:rgba(255,144,106,.06);filter:blur(30px)"></div>
    <div class="flex justify-between items-start mb-3">
      <div><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mb-1">Total Screen Time Today</div><div class="hf text-4xl font-black">2<span class="text-on-surface-variant text-2xl">h</span> 14<span class="text-on-surface-variant text-2xl">m</span></div></div>
      <div class="text-right"><div class="hf text-3xl font-black text-primary">65%</div><div class="text-[10px] text-on-surface-variant font-black mt-1">of daily goal</div></div>
    </div>
    <div class="blade mb-2"><div class="bf" style="width:65%"></div></div>
    <div class="flex items-center gap-2 mt-3"><span class="material-symbols-outlined text-primary text-lg">security</span><span class="text-sm text-on-surface-variant">Time protected: <span class="text-primary font-bold">45m</span> · Shield active</span></div>
  </div>
  <!-- app list -->
  <div class="card mb-4"><div class="flex justify-between items-center mb-4"><div class="hf text-base font-black">Controlled Apps</div><button class="w-8 h-8 rounded-xl bg-surface-variant border-none cursor-pointer text-primary flex items-center justify-center"><span class="material-symbols-outlined text-lg">add</span></button></div>
    <div class="flex flex-col gap-3">
      <div class="shield-app-row flex justify-between items-center p-3 rounded-2xl" style="background:var(--shield-row-bg,#262626);cursor:pointer;transition:background .2s"><div class="flex items-center gap-3"><span class="material-symbols-outlined text-pink-400">camera_alt</span><div><div class="shield-row-text font-bold text-sm">Instagram</div><div class="text-[11px] text-on-surface-variant">Usage: 32m · Limit: 45m</div></div></div><div><div class="blade" style="width:80px"><div class="bf" style="width:71%"></div></div></div></div>
      <div class="shield-app-row flex justify-between items-center p-3 rounded-2xl" style="background:var(--shield-row-bg,#262626);cursor:pointer;transition:background .2s"><div class="flex items-center gap-3"><span class="material-symbols-outlined text-red-400">play_circle</span><div><div class="shield-row-text font-bold text-sm">YouTube</div><div class="text-[11px] text-on-surface-variant">Usage: 54m · Limit: 60m</div></div></div><div><div class="blade" style="width:80px"><div class="bf" style="width:90%"></div></div></div></div>
      <div class="shield-app-row flex justify-between items-center p-3 rounded-2xl" style="background:var(--shield-row-bg,#262626);cursor:pointer;transition:background .2s"><div class="flex items-center gap-3"><span class="material-symbols-outlined text-sky-400">chat_bubble</span><div><div class="shield-row-text font-bold text-sm">Twitter</div><div class="text-[11px] text-on-surface-variant">Usage: 12m · Limit: 30m</div></div></div><div><div class="blade" style="width:80px"><div class="bf" style="width:40%"></div></div></div></div>
      <div class="shield-app-row flex justify-between items-center p-3 rounded-2xl border border-outline-variant/20" style="cursor:pointer;transition:background .2s"><div class="flex items-center gap-3"><span class="material-symbols-outlined" style="color:#ff004f">music_video</span><div><div class="shield-row-text font-bold text-sm">TikTok</div><div class="text-[11px] text-red-400 font-bold">Over limit! 36m / 20m</div></div></div><div><div class="blade" style="width:80px"><div class="bf" style="width:100%;background:linear-gradient(90deg,#ff716c,#ff004f)"></div></div></div></div>
    </div>
  </div>
  <!-- shield AI -->
  <div class="card" style="background:linear-gradient(135deg,#1a1a1a,#131313);border:1px solid rgba(255,144,106,.15)"><div class="flex items-center gap-3 mb-2"><span class="material-symbols-outlined text-primary">psychology</span><div class="hf text-base font-black text-primary">Momentum Shield AI</div></div><div class="text-sm text-on-surface-variant">Our neural network predicts when you're most likely to scroll impulsively and proactively activates protection.</div></div>
</div>"""

SCREENS['breathing'] = """<div id="s-breathing" class="screen" style="text-align:center">
  <p class="text-on-surface-variant font-bold uppercase tracking-widest text-xs mb-1 text-left">Breathwork · Cycle 1 of 3</p>
  <h2 class="hf text-5xl font-black tracking-tighter mb-8 text-left">Breathe<br/><span class="text-primary">Exercise</span></h2>
  <!-- phase indicator -->
  <div class="flex gap-2 justify-center mb-8">
    <div id="ph-inhale" class="chip on">Inhale</div>
    <div id="ph-hold" class="chip">Hold</div>
    <div id="ph-exhale" class="chip">Exhale</div>
  </div>
  <!-- breathing circle -->
  <div class="relative flex items-center justify-center mb-8" style="height:220px">
    <div id="b-outer" class="breathe-ring absolute rounded-full" style="width:200px;height:200px;background:rgba(255,144,106,0.08);border:1px solid rgba(255,144,106,0.2)"></div>
    <div id="b-inner" class="absolute rounded-full flex items-center justify-center" style="width:140px;height:140px;background:rgba(255,144,106,0.15);border:2px solid rgba(255,144,106,0.4)">
      <div class="hf text-5xl font-black text-primary" id="b-count">4</div>
    </div>
  </div>
  <div id="b-label" class="hf text-2xl font-black text-primary mb-2">INHALE</div>
  <div class="text-on-surface-variant text-sm mb-8">Breathe before you scroll.<br/>Your focus will thank you.</div>
  <!-- controls -->
  <div class="flex gap-3 px-4">
    <button id="breath-btn" onclick="toggleBreath()" class="flex-1 py-4 rounded-2xl bg-primary text-on-primary font-black border-none cursor-pointer">START</button>
    <button onclick="navigate('habits')" class="flex-1 py-4 rounded-2xl bg-surface-container text-on-surface-variant font-black border-none cursor-pointer">SKIP</button>
  </div>
  <!-- cycle stats -->
  <div class="grid grid-cols-3 gap-3 mt-5">
    <div class="card py-3"><div class="hf text-2xl font-black text-primary">3</div><div class="text-[9px] text-on-surface-variant font-black uppercase tracking-wider mt-1">Cycles</div></div>
    <div class="card py-3"><div class="hf text-2xl font-black text-secondary">4-4-4</div><div class="text-[9px] text-on-surface-variant font-black uppercase tracking-wider mt-1">Pattern</div></div>
    <div class="card py-3"><div class="hf text-2xl font-black text-tertiary">2m</div><div class="text-[9px] text-on-surface-variant font-black uppercase tracking-wider mt-1">Duration</div></div>
  </div>
</div>"""

SCREENS['report'] = """<div id="s-report" class="screen">
  <div class="flex justify-between items-start mb-1"><p class="text-on-surface-variant font-bold uppercase tracking-widest text-xs">Apr 7 – Apr 13, 2026</p><button class="bg-surface-container border-none rounded-xl p-2 cursor-pointer text-on-surface-variant"><span class="material-symbols-outlined text-lg">share</span></button></div>
  <h2 class="hf text-5xl font-black tracking-tighter mb-5">Weekly<br/><span class="text-primary">Report</span></h2>
  <!-- big stat -->
  <div class="card mb-4 relative overflow-hidden" style="background:linear-gradient(135deg,#1a1a1a,#131313)">
    <div style="position:absolute;right:-30px;bottom:-30px;width:150px;height:150px;border-radius:50%;background:rgba(255,144,106,.07);filter:blur(40px)"></div>
    <div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mb-1">Total Screen Time This Week</div>
    <div class="hf text-5xl font-black mb-2">14<span class="text-on-surface-variant text-2xl">h</span> 32<span class="text-on-surface-variant text-2xl">m</span></div>
    <div class="flex items-center gap-1 text-green-400 text-sm font-bold"><span class="material-symbols-outlined text-base">arrow_downward</span>2h 15m less than last week</div>
    <!-- day bars -->
    <div class="flex gap-1 mt-4 items-end justify-between">
      <div class="flex flex-col items-center gap-1"><div class="w-7 rounded-t-md bg-primary" style="height:50px"></div><span class="text-[9px] text-on-surface-variant font-black">M</span></div>
      <div class="flex flex-col items-center gap-1"><div class="w-7 rounded-t-md bg-primary" style="height:35px"></div><span class="text-[9px] text-on-surface-variant font-black">T</span></div>
      <div class="flex flex-col items-center gap-1"><div class="w-7 rounded-t-md" style="height:60px;background:rgba(255,144,106,.4)"></div><span class="text-[9px] text-on-surface-variant font-black">W</span></div>
      <div class="flex flex-col items-center gap-1"><div class="w-7 rounded-t-md bg-primary" style="height:40px"></div><span class="text-[9px] text-on-surface-variant font-black">T</span></div>
      <div class="flex flex-col items-center gap-1"><div class="w-7 rounded-t-md bg-primary" style="height:55px"></div><span class="text-[9px] text-on-surface-variant font-black">F</span></div>
      <div class="flex flex-col items-center gap-1"><div class="w-7 rounded-t-md" style="height:25px;background:rgba(255,144,106,.3)"></div><span class="text-[9px] text-on-surface-variant font-black">S</span></div>
      <div class="flex flex-col items-center gap-1"><div class="w-7 rounded-t-md" style="height:20px;background:rgba(255,144,106,.2)"></div><span class="text-[9px] text-on-surface-variant font-black">S</span></div>
    </div>
  </div>
  <div class="grid grid-cols-2 gap-3 mb-4">
    <div class="card text-center"><span class="material-symbols-outlined text-primary mb-1">security</span><div class="hf text-3xl font-black text-primary">6h 48m</div><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mt-1">Time Protected</div><div class="text-xs text-on-surface-variant mt-1">38 opens blocked</div></div>
    <div class="card text-center"><span class="material-symbols-outlined text-secondary mb-1">event_repeat</span><div class="hf text-3xl font-black text-secondary">79%</div><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mt-1">Habit Rate</div><div class="text-xs text-on-surface-variant mt-1">23 of 29 done</div></div>
  </div>
  <div class="card mb-4"><div class="hf text-base font-black mb-3">App Breakdown</div>
    <div class="flex flex-col gap-2">
      <div class="flex justify-between items-center"><div class="flex items-center gap-2"><span class="material-symbols-outlined text-red-400 text-lg">play_circle</span><span class="text-sm font-bold">YouTube</span></div><div class="flex items-center gap-2"><div class="blade" style="width:100px"><div class="bf" style="width:75%"></div></div><span class="text-xs text-on-surface-variant font-bold">3h 02m</span></div></div>
      <div class="flex justify-between items-center"><div class="flex items-center gap-2"><span class="material-symbols-outlined text-pink-400 text-lg">camera_alt</span><span class="text-sm font-bold">Instagram</span></div><div class="flex items-center gap-2"><div class="blade" style="width:100px"><div class="bf" style="width:55%"></div></div><span class="text-xs text-on-surface-variant font-bold">2h 14m</span></div></div>
      <div class="flex justify-between items-center"><div class="flex items-center gap-2"><span class="material-symbols-outlined text-lg" style="color:#ff004f">music_video</span><span class="text-sm font-bold">TikTok</span></div><div class="flex items-center gap-2"><div class="blade" style="width:100px"><div class="bf" style="width:33%"></div></div><span class="text-xs text-on-surface-variant font-bold">1h 20m</span></div></div>
    </div>
  </div>
  <div class="card" style="background:linear-gradient(135deg,#1a1a1a,#131313);border:1px solid rgba(255,144,106,.15)"><span class="material-symbols-outlined text-primary">trending_up</span><p class="text-sm text-on-surface-variant mt-1">Momentum is building. You saved nearly <span class="text-primary font-bold">150 minutes</span> from mindless scrolling this week.</p></div>
</div>"""

SCREENS['achievements'] = """<div id="s-achievements" class="screen">
  <p class="text-on-surface-variant font-bold uppercase tracking-widest text-xs mb-1">Your Legacy</p>
  <h2 class="hf text-5xl font-black tracking-tighter mb-2">Achieve<span class="text-primary">ments</span></h2>
  <p class="text-on-surface-variant text-sm mb-5">You've forged a 24-day streak. Every badge is earned.</p>
  <div class="flex gap-3 mb-5">
    <div class="card flex-1 text-center py-3"><div class="hf text-3xl font-black text-primary">12</div><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mt-1">Unlocked</div></div>
    <div class="card flex-1 text-center py-3"><div class="hf text-3xl font-black text-on-surface-variant">08</div><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mt-1">Remaining</div></div>
  </div>
  <!-- badges grid -->
  <div class="grid grid-cols-2 gap-3">
    <div class="card flex items-center gap-3"><div class="w-12 h-12 rounded-2xl bg-primary/20 flex items-center justify-center flex-shrink-0"><span class="material-symbols-outlined text-primary">local_fire_department</span></div><div><div class="font-black text-sm">7-Day Streak</div><div class="text-[10px] text-on-surface-variant mt-1">Unbroken discipline for a week.</div><div class="text-[10px] text-primary font-bold mt-1">✓ COMPLETED</div></div></div>
    <div class="card flex items-center gap-3"><div class="w-12 h-12 rounded-2xl bg-primary/20 flex items-center justify-center flex-shrink-0"><span class="material-symbols-outlined text-primary">bolt</span></div><div><div class="font-black text-sm">Focus Master</div><div class="text-[10px] text-on-surface-variant mt-1">50 sessions, zero distractions.</div><div class="text-[10px] text-primary font-bold mt-1">✓ COMPLETED</div></div></div>
    <div class="card flex items-center gap-3"><div class="w-12 h-12 rounded-2xl bg-primary/20 flex items-center justify-center flex-shrink-0"><span class="material-symbols-outlined text-primary">crown</span></div><div><div class="font-black text-sm">Consistency King</div><div class="text-[10px] text-on-surface-variant mt-1">100% targets for 30 days.</div><div class="text-[10px] text-primary font-bold mt-1">✓ COMPLETED</div></div></div>
    <div class="card flex items-center gap-3"><div class="w-12 h-12 rounded-2xl bg-primary/20 flex items-center justify-center flex-shrink-0"><span class="material-symbols-outlined text-primary">rocket_launch</span></div><div><div class="font-black text-sm">Fast Starter</div><div class="text-[10px] text-on-surface-variant mt-1">Session before 6 AM.</div><div class="text-[10px] text-primary font-bold mt-1">✓ COMPLETED</div></div></div>
    <div class="card flex items-center gap-3 opacity-40"><div class="w-12 h-12 rounded-2xl bg-surface-variant flex items-center justify-center flex-shrink-0"><span class="material-symbols-outlined text-on-surface-variant">emoji_events</span></div><div><div class="font-black text-sm">30-Day Warrior</div><div class="text-[10px] text-on-surface-variant mt-1">Complete 30-day challenge.</div><div class="blade mt-1" style="width:80px"><div class="bf" style="width:60%"></div></div></div></div>
    <div class="card flex items-center gap-3 opacity-40"><div class="w-12 h-12 rounded-2xl bg-surface-variant flex items-center justify-center flex-shrink-0"><span class="material-symbols-outlined text-on-surface-variant">psychology</span></div><div><div class="font-black text-sm">Mind Palace</div><div class="text-[10px] text-on-surface-variant mt-1">100h total meditation.</div><div class="blade mt-1" style="width:80px"><div class="bf" style="width:30%"></div></div></div></div>
  </div>
</div>"""

SCREENS['add'] = """<div id="s-add" class="screen">
  <div class="flex items-center gap-3 mb-1"><button onclick="navigate('habits')" class="w-9 h-9 rounded-xl bg-surface-container border-none cursor-pointer text-on-surface-variant flex items-center justify-center"><span class="material-symbols-outlined text-lg">arrow_back</span></button><p class="text-on-surface-variant font-bold uppercase tracking-widest text-xs">New Habit</p></div>
  <h2 class="hf text-5xl font-black tracking-tighter mb-6">New<br/><span class="text-primary">Habit</span></h2>
  <div class="card mb-4"><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mb-2">Habit Name</div><input type="text" placeholder="e.g. Deep Work Session" class="w-full rounded-xl px-4 py-3 font-bold border-none outline-none text-sm focus:ring-1 focus:ring-primary" style="background:var(--form-input-bg,#262626);color:var(--text,#fff)"/></div>
  <div class="card mb-4"><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mb-2">Goal</div><input type="text" placeholder="e.g. 60 mins / 5 km / 20 pages" class="w-full rounded-xl px-4 py-3 font-bold border-none outline-none text-sm focus:ring-1 focus:ring-primary" style="background:var(--form-input-bg,#262626);color:var(--text,#fff)"/></div>
  <div class="card mb-4"><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mb-3">Category</div>
    <div class="flex gap-2 flex-wrap">
      <button class="chip on">Productivity</button>
      <button class="chip">Wellness</button>
      <button class="chip">Mindset</button>
      <button class="chip">Fitness</button>
      <button class="chip">Mindfulness</button>
    </div>
  </div>
  <div class="card mb-4"><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mb-3">Frequency</div>
    <div class="flex gap-2">
      <button class="chip on">Everyday</button>
      <button class="chip">Weekdays</button>
      <button class="chip">Custom</button>
    </div>
    <div class="flex gap-2 mt-3">
      <div class="flex flex-col items-center gap-1"><div class="w-9 h-9 rounded-full bg-primary flex items-center justify-center text-on-primary font-black text-sm">M</div></div>
      <div class="flex flex-col items-center gap-1"><div class="w-9 h-9 rounded-full bg-primary flex items-center justify-center text-on-primary font-black text-sm">T</div></div>
      <div class="flex flex-col items-center gap-1"><div class="w-9 h-9 rounded-full bg-primary flex items-center justify-center text-on-primary font-black text-sm">W</div></div>
      <div class="flex flex-col items-center gap-1"><div class="w-9 h-9 rounded-full bg-primary flex items-center justify-center text-on-primary font-black text-sm">T</div></div>
      <div class="flex flex-col items-center gap-1"><div class="w-9 h-9 rounded-full bg-primary flex items-center justify-center text-on-primary font-black text-sm">F</div></div>
      <div class="flex flex-col items-center gap-1"><div class="w-9 h-9 rounded-full bg-surface-variant flex items-center justify-center text-on-surface-variant font-black text-sm">S</div></div>
      <div class="flex flex-col items-center gap-1"><div class="w-9 h-9 rounded-full bg-surface-variant flex items-center justify-center text-on-surface-variant font-black text-sm">S</div></div>
    </div>
  </div>
  <div class="card mb-6"><div class="text-[10px] text-on-surface-variant font-black uppercase tracking-wider mb-2">Reminder Time</div>
    <div class="flex items-center gap-3"><span class="material-symbols-outlined text-primary">schedule</span><input type="time" value="07:00" class="rounded-xl px-4 py-3 font-black border-none outline-none text-base focus:ring-1 focus:ring-primary" style="background:var(--form-input-bg,#262626);color:var(--text,#fff)"/></div>
  </div>
  <button onclick="navigate('habits')" class="w-full py-4 rounded-2xl bg-primary text-on-primary font-black text-base border-none cursor-pointer tracking-widest">CREATE HABIT</button>
</div>"""

SCREENS['settings'] = """<div id="s-settings" class="screen">
  <p class="text-on-surface-variant font-bold uppercase tracking-widest text-xs mb-1">Account</p>
  <h2 class="hf text-5xl font-black tracking-tighter mb-5">Settings</h2>
  <!-- profile -->
  <div class="card mb-4 flex items-center gap-4">
    <div class="w-14 h-14 rounded-2xl bg-primary/20 flex items-center justify-center flex-shrink-0"><span class="hf text-xl font-black text-primary">PM</span></div>
    <div><div class="font-black text-base">PeakMomentum User</div><div class="text-on-surface-variant text-xs mt-1">user@peakmomentum.app</div></div>
    <button class="ml-auto bg-surface-variant border-none rounded-xl p-2 cursor-pointer text-on-surface-variant"><span class="material-symbols-outlined text-lg">edit</span></button>
  </div>
  <!-- general -->
  <div class="card mb-4"><div class="text-[10px] text-primary font-black uppercase tracking-widest mb-3">General</div>
    <div class="flex flex-col gap-3">
      <div class="flex justify-between items-center"><span class="text-sm font-bold">Start week from Sunday</span><button class="tog" onclick="this.classList.toggle('on')"></button></div>
      <div class="flex justify-between items-center"><span class="text-sm font-bold">Use 24hr clock</span><button class="tog on" onclick="this.classList.toggle('on')"></button></div>
      <div class="flex justify-between items-center"><span class="text-sm font-bold">Language</span><span class="text-on-surface-variant text-sm font-bold flex items-center gap-1">English <span class="material-symbols-outlined text-base">chevron_right</span></span></div>
      <div class="flex justify-between items-center"><span class="text-sm font-bold">Notifications</span><span class="text-on-surface-variant text-sm font-bold flex items-center gap-1">On <span class="material-symbols-outlined text-base">chevron_right</span></span></div>
    </div>
  </div>
  <!-- appearance -->
  <div class="card mb-4"><div class="text-[10px] text-primary font-black uppercase tracking-widest mb-3">Appearance</div>
    <div class="flex flex-col gap-3">
      <div class="flex justify-between items-center"><span class="text-sm font-bold">Theme</span><span class="text-on-surface-variant text-sm font-bold flex items-center gap-1">Dark <span class="material-symbols-outlined text-base">chevron_right</span></span></div>
      <div class="flex justify-between items-center"><span class="text-sm font-bold">Haptic Feedback</span><button class="tog on" onclick="this.classList.toggle('on')"></button></div>
      <div class="flex justify-between items-center"><span class="text-sm font-bold">Animations</span><button class="tog on" onclick="this.classList.toggle('on')"></button></div>
    </div>
  </div>
  <!-- shield settings -->
  <div class="card mb-4"><div class="text-[10px] text-primary font-black uppercase tracking-widest mb-3">Shield Settings</div>
    <div class="flex flex-col gap-3">
      <div class="flex justify-between items-center"><span class="text-sm font-bold">Default open delay</span><span class="text-on-surface-variant text-sm font-bold flex items-center gap-1">10 sec <span class="material-symbols-outlined text-base">chevron_right</span></span></div>
      <div class="flex justify-between items-center"><span class="text-sm font-bold">Default session limit</span><span class="text-on-surface-variant text-sm font-bold flex items-center gap-1">5 min <span class="material-symbols-outlined text-base">chevron_right</span></span></div>
      <div class="flex justify-between items-center"><span class="text-sm font-bold">Focus Time Schedule</span><span class="text-on-surface-variant text-sm font-bold flex items-center gap-1">Set <span class="material-symbols-outlined text-base">chevron_right</span></span></div>
    </div>
  </div>
  <!-- data -->
  <div class="card mb-6"><div class="text-[10px] text-primary font-black uppercase tracking-widest mb-3">Data</div>
    <div class="flex flex-col gap-3">
      <button class="flex justify-between items-center w-full bg-transparent border-none cursor-pointer text-left"><span class="text-sm font-bold text-on-surface">Export my data</span><span class="material-symbols-outlined text-on-surface-variant text-base">download</span></button>
      <button class="flex justify-between items-center w-full bg-transparent border-none cursor-pointer text-left"><span class="text-sm font-bold text-error">Reset all data</span><span class="material-symbols-outlined text-error text-base">delete</span></button>
    </div>
  </div>
  <div class="text-center text-[10px] text-on-surface-variant font-bold">PeakMomentum · v2.4 · Obsidian OS</div>
</div>"""

JS = """
<script>
// Navigation
function navigate(id) {
  document.querySelectorAll('.screen').forEach(s => s.classList.remove('active'));
  document.getElementById('s-'+id).classList.add('active');
  document.querySelectorAll('.nav-a').forEach(b => {
    const active = b.getAttribute('data-screen') === id;
    b.classList.toggle('active', active);
  });
}

// Performance tabs
function switchTab(t) {
  document.getElementById('v-hm').style.display = t==='hm'?'block':'none';
  document.getElementById('v-st').style.display = t==='st'?'block':'none';
  document.getElementById('tab-hm').className = 'px-6 py-2 rounded-lg font-bold text-sm tracking-wide transition-all ' + (t==='hm'?'bg-surface-container-highest text-primary':'text-on-surface-variant');
  document.getElementById('tab-st').className = 'px-6 py-2 rounded-lg font-bold text-sm tracking-wide transition-all ' + (t==='st'?'bg-surface-container-highest text-primary':'text-on-surface-variant');
}

// Heatmap
(function() {
  const g = document.getElementById('heatmap');
  if (!g) return;
  const lvls = [0,1,3,2,3,1,0,3,3,3,2,3,1,2,3,3,3,3,2,2,3,1,2,3,3,3,2,0,2,1,3];
  const clrs = ['#262626','rgba(255,144,106,0.25)','rgba(255,144,106,0.55)','#ff906a'];
  for(let i=0;i<35;i++){
    const c = document.createElement('div');
    const l = i < lvls.length ? lvls[i] : Math.floor(Math.random()*4);
    c.className = 'heat-cell';
    c.style.cssText = 'aspect-ratio:1/1;border-radius:5px;background:'+clrs[l]+(l===3?';box-shadow:0 0 6px rgba(255,144,106,0.4)':'');
    g.appendChild(c);
  }
})();

// Focus Timer
let focusInterval = null, focusSecs = 25*60, focusTotal = 25*60, focusRunning = false;
function updateTimerDisplay() {
  const m = String(Math.floor(focusSecs/60)).padStart(2,'0');
  const s = String(focusSecs%60).padStart(2,'0');
  document.getElementById('timer-display').textContent = m+':'+s;
  document.getElementById('timer-bar').style.width = (focusSecs/focusTotal*100)+'%';
}
function toggleFocus() {
  if(focusRunning) {
    clearInterval(focusInterval); focusRunning=false;
    document.getElementById('focus-btn').textContent='RESUME SESSION';
  } else {
    focusRunning=true;
    document.getElementById('focus-btn').textContent='PAUSE SESSION';
    focusInterval = setInterval(()=>{
      if(focusSecs>0){focusSecs--;updateTimerDisplay();}
      else{clearInterval(focusInterval);focusRunning=false;document.getElementById('focus-btn').textContent='START SESSION';focusSecs=focusTotal;updateTimerDisplay();}
    },1000);
  }
}
function resetFocus(){clearInterval(focusInterval);focusRunning=false;focusSecs=focusTotal;updateTimerDisplay();document.getElementById('focus-btn').textContent='START SESSION';}
function setTimer(m,btn){
  resetFocus(); focusTotal=m*60; focusSecs=m*60; updateTimerDisplay();
  document.querySelectorAll('.chip').forEach(c=>c.classList.remove('on'));
  btn.classList.add('on');
}

// Breathing
let breathRunning=false, breathInterval=null, breathPhase=0;
const phases=[{l:'INHALE',d:4,id:'ph-inhale'},{l:'HOLD',d:4,id:'ph-hold'},{l:'EXHALE',d:4,id:'ph-exhale'}];
function updateBreath(ph,count){
  document.getElementById('b-label').textContent=phases[ph].l;
  document.getElementById('b-count').textContent=count;
  document.querySelectorAll('#ph-inhale,#ph-hold,#ph-exhale').forEach(e=>e.classList.remove('on'));
  document.getElementById(phases[ph].id).classList.add('on');
  const r=document.getElementById('b-outer');
  if(ph===0){r.style.animation='breathe-in 4s ease-in-out forwards'}
  else if(ph===2){r.style.animation='breathe-out 4s ease-in-out forwards'}
}
function toggleBreath(){
  if(breathRunning){clearInterval(breathInterval);breathRunning=false;document.getElementById('breath-btn').textContent='START';}
  else{breathRunning=true;document.getElementById('breath-btn').textContent='STOP';
    let ph=0,count=phases[0].d;
    updateBreath(ph,count);
    breathInterval=setInterval(()=>{
      count--;
      if(count<=0){ph=(ph+1)%3;count=phases[ph].d;}
      updateBreath(ph,count);
    },1000);
  }
}

// Chip toggle for chips in add screen
document.querySelectorAll('#s-add .chip').forEach(c=>{c.onclick=function(){const g=this.closest('.flex');if(g){g.querySelectorAll('.chip').forEach(x=>x.classList.remove('on'));}this.classList.add('on');}});
</script>"""

TAIL = """</div></body></html>"""

with open('C:/Users/SARJEEL/Desktop/PeakMomentum/app.html','w',encoding='utf-8') as f:
    f.write(HEAD)
    f.write(HEADER)
    # Write all screens
    for sid, scr in SCREENS.items():
        f.write(scr)
    # Write nav
    f.write(nav('habits'))
    f.write(JS)
    f.write(TAIL)

print("app.html written successfully!")
print(f"Screens: {list(SCREENS.keys())}")
