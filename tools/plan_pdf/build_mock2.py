import json, subprocess, sys, os
import pymupdf

D = os.path.dirname(os.path.abspath(__file__))
FD = os.path.join(D, '..', 'pdf', 'fonts')
FD = os.path.abspath(FD)
OUT = sys.argv[1]
W, H = 594.96, 841.92
INK = '#14213d'; GOLD = '#ffc733'; RED = '#ff4d3d'; MINT = '#2ec4a6'; VIOLET = '#7b61ff'
PAPER = '#fff6e0'; CARD = '#fffbf0'; NAVY = '#0b132b'; GRAY = '#5a6479'
img = lambda n: f'file://{D}/{n}'

CSS = f"""
@font-face {{ font-family:'Arch'; src:url('file://{FD}/ArchivoBlack.ttf'); }}
""" + ''.join(f"@font-face {{ font-family:'Inter'; font-weight:{w}; src:url('file://{FD}/Inter-{w}.ttf'); }}\n" for w in (400, 500, 600, 700, 800)) + f"""
html,body{{margin:0;padding:0}}
.page{{width:{W}pt;height:{H}pt;background:{PAPER};position:relative;overflow:hidden;font-family:Inter;color:{INK}}}
.badge{{position:absolute;left:37.5pt;top:40.5pt;width:38.3pt;height:38.3pt;border-radius:50%;background:{GOLD};border:1.5pt solid {INK};
  box-shadow:2.6pt 2.6pt 0 {INK};font-family:Arch;font-size:15pt;display:flex;align-items:center;justify-content:center}}
.kick{{position:absolute;left:92pt;top:48.3pt;font-weight:700;font-size:7.2pt;letter-spacing:1.3pt;color:{RED};text-transform:uppercase}}
.title{{position:absolute;left:92pt;top:58.6pt;font-family:Arch;font-size:21pt;line-height:24pt}}
.rule{{position:absolute;left:36.8pt;top:90pt;width:522pt;height:2.2pt;background:{INK}}}
.body{{position:absolute;left:36.8pt;right:36.2pt;top:104pt}}
.intro{{font-size:10.2pt;line-height:14.6pt;margin:0 0 13pt}}
h2{{font-family:Arch;font-weight:400;font-size:11.5pt;margin:0 0 8pt}}
.grid{{display:grid;gap:11pt 11.3pt;margin-bottom:16pt}}
.g2{{grid-template-columns:repeat(2,1fr)}} .g3{{grid-template-columns:repeat(3,1fr)}} .g4{{grid-template-columns:repeat(4,1fr)}}
.card{{background:{CARD};border:1.5pt solid {INK};border-radius:8pt;box-shadow:3.2pt 3.2pt 0 {INK};padding:9pt 10pt 9.5pt}}
.tag{{display:inline-block;font-weight:700;font-size:6.6pt;letter-spacing:.9pt;color:#fff;background:{INK};border-radius:3pt;padding:2.4pt 5pt 2.2pt;margin-bottom:5pt;text-transform:uppercase}}
.tag.red{{background:{RED}}} .tag.mint{{background:{MINT}}} .tag.gold{{background:{GOLD};color:{INK}}} .tag.violet{{background:{VIOLET}}}
.ct{{font-family:Arch;font-size:9.6pt;line-height:12.5pt;margin:0 0 3pt}}
.cb{{font-size:8.6pt;line-height:12.2pt;margin:0}}
.foot{{position:absolute;left:36.8pt;top:816.2pt;font-weight:700;font-size:7.5pt;letter-spacing:1.2pt;color:{GRAY}}}
.pno{{position:absolute;right:36.3pt;top:813.4pt;font-family:Arch;font-size:11pt}}
.shot{{border:1.5pt solid {INK};border-radius:8pt;box-shadow:3.2pt 3.2pt 0 {INK};overflow:hidden;position:relative;background:{INK}}}
.shot img{{display:block;width:100%}}
.cap{{position:absolute;left:7pt;top:7pt;font-weight:800;font-size:6.6pt;letter-spacing:.9pt;text-transform:uppercase;background:{INK};color:#fff;border-radius:3pt;padding:2.6pt 5pt 2.3pt}}
.cap.gold{{background:{GOLD};color:{INK}}} .cap.red{{background:{RED}}} .cap.mint{{background:{MINT}}}
.note{{font-size:7.6pt;line-height:10.6pt;color:{GRAY};margin:5pt 0 0}}
.dark{{background:{INK};color:#fff;border-radius:8pt;box-shadow:3.2pt 3.2pt 0 {NAVY};padding:12pt 13pt}}
.dark .ct{{color:{GOLD}}} .dark .cb{{color:#dfe5f2}}
table{{width:100%;border-collapse:separate;border-spacing:0;font-size:8.3pt;line-height:11.4pt;background:{CARD};border:1.5pt solid {INK};border-radius:8pt;box-shadow:3.2pt 3.2pt 0 {INK};overflow:hidden}}
th,td{{padding:6pt 7pt;text-align:left;vertical-align:top;border-bottom:1pt solid #e6dcc4}}
th{{font-family:Arch;font-weight:400;font-size:8.6pt;background:#f3e8cc}}
tr:last-child td{{border-bottom:none}}
td:first-child{{font-weight:700;width:80pt}}
.pick{{background:#fff1c2}}
ul{{margin:0;padding-left:12pt}} li{{margin:0 0 3pt}}
.pill{{display:inline-block;font-weight:700;font-size:7pt;border:1.2pt solid {INK};border-radius:20pt;padding:2pt 6pt;margin:0 3pt 3pt 0;background:{CARD}}}
.bar{{height:19pt;border:1.3pt solid {INK};border-radius:4pt;display:flex;overflow:hidden;font-size:6.8pt;font-weight:700}}
.bar div{{display:flex;align-items:center;justify-content:center;border-right:1.3pt solid {INK}}}
.bar div:last-child{{border-right:none}}
"""

FOOT = 'STEAL ESTATE / LOOK OPTION (MOCK)'


def page(num, kicker, title, inner, pno):
    return (f'<div class="page"><div class="badge">{num}</div><div class="kick">{kicker}</div><div class="title">{title}</div>'
            f'<div class="rule"></div><div class="body">{inner}</div><div class="foot">{FOOT}</div><div class="pno">{pno}</div></div>')


def card(tag, title, body, tagcls=''):
    t = f'<div class="tag {tagcls}">{tag}</div>' if tag else ''
    return f'<div class="card">{t}<p class="ct">{title}</p><p class="cb">{body}</p></div>'


def shot(src, cap, capcls='', extra=''):
    return f'<div class="shot" style="{extra}"><img src="{img(src)}"><div class="cap {capcls}">{cap}</div></div>'


pages = []
FOOT = 'STEAL ESTATE / FULL-DETAIL LOOK (MOCK)'


def page(num, kicker, title, inner, pno):
    return (f'<div class="page"><div class="badge">{num}</div><div class="kick">{kicker}</div><div class="title">{title}</div>'
            f'<div class="rule"></div><div class="body">{inner}</div><div class="foot">{FOOT}</div><div class="pno">{pno}</div></div>')


CSS += f"""
.tile{{border:1.5pt solid {INK};border-radius:8pt;box-shadow:3.2pt 3.2pt 0 {INK};overflow:hidden;position:relative;background:{INK}}}
.tile img{{display:block;width:100%;height:100%;object-fit:cover}}
.crew4{{display:grid;grid-template-columns:repeat(4,1fr);gap:11pt;margin:12pt 0 0}}
.crew4 .tile{{height:150pt}}
.det{{font-size:7.9pt;line-height:11pt;margin:6pt 0 0;padding-left:10pt}} .det li{{margin:0 0 2.2pt}}
.nm{{font-family:Arch;font-size:10.5pt;margin:7pt 0 0}} .ob{{font-weight:700;font-size:6.6pt;letter-spacing:.8pt;color:{RED};text-transform:uppercase}}
.zoom{{display:grid;grid-template-columns:repeat(3,1fr);gap:11pt;margin:12pt 0 14pt}} .zoom .tile{{height:118pt}}
.k{{font-weight:800;color:{INK}}}
"""

# ---------------------------------------------------------------- 1 cover
pages.append(f"""
<div class="page" style="background:{NAVY};color:#fff">
 <div style="position:absolute;left:0;top:0;width:{W}pt;height:560pt;background:url('{img('hero.jpg')}') 62% center/cover"></div>
 <div style="position:absolute;left:0;top:330pt;width:{W}pt;height:232pt;background:linear-gradient(rgba(11,19,43,0),{NAVY})"></div>
 <div style="position:absolute;left:37pt;top:34pt;font-weight:800;font-size:7.4pt;letter-spacing:1.4pt;color:{NAVY};background:{GOLD};border:1.3pt solid {NAVY};border-radius:3pt;padding:3pt 6pt">MOCK · LOOK OPTION · NOT A DECISION YET</div>
 <div style="position:absolute;left:37pt;top:470pt;font-family:Arch;font-size:44pt;line-height:44pt;color:#fff;text-shadow:3pt 3pt 0 {RED}">STEAL<br><span style="color:{GOLD}">ESTATE</span></div>
 <div style="position:absolute;left:37pt;top:578pt;font-family:Arch;font-size:19pt;color:#fff">The full-detail look</div>
 <div style="position:absolute;left:37pt;top:606pt;width:330pt;font-size:10.4pt;line-height:15pt;color:#dfe5f2">Every character and building modelled in detail, now with bounced light, rooms behind the windows, puddles that reflect, a busier street and a first moving test clip.</div>
 <div style="position:absolute;right:37pt;top:582pt;text-align:right;font-size:7pt;letter-spacing:1pt;font-weight:700;color:#8e9ab5;line-height:20pt">
  IMAGES<br><span style="color:#fff;font-size:9.6pt;letter-spacing:0">Real-time 3D, made by code</span><br>
  BASED ON<br><span style="color:#fff;font-size:9.6pt;letter-spacing:0">Game Plan v6</span><br>
  PREPARED<br><span style="color:#fff;font-size:9.6pt;letter-spacing:0">13 Dec 2026</span></div>
 <div style="position:absolute;left:37pt;right:37pt;top:712pt;border-top:1.2pt solid #2a3a63;padding-top:11pt;font-size:8.6pt;line-height:12.6pt;color:#b9c3d9">
  Oinkers runs down Gold Bar Blvd with a stolen title deed while Vaultie gives chase. Everything in this document (models, textures, lighting, the town) was built from code, with no image files, asset packs or AI images. This second pass adds the six upgrades listed on page 2. v6 stays the plan of record until you choose on page 9.</div>
</div>""")

# ---------------------------------------------------------------- 2 crew
crew = [
    ('p0', 'Oinkers', 'Piggy bank', ['Glazed ceramic body with painted daisies and a gold pinstripe', 'Gold coin half-way into the slot', 'Velvet cape with woven cloth and folds', 'Smug half-lidded eyes behind a cloth mask with a knot']),
    ('p1', 'Vaultie', 'Walking safe', ['Steel enamel with chipped paint and worn edges', 'Working-looking dial with printed numbers', 'Brass spoked handle and chrome hinges', 'Gold pinstripe door with a maker\'s name']),
    ('p2', 'Sackett', 'Money bag', ['Woven burlap with a lumpy, stuffed shape', 'Rope tie with frayed ends, cash poking out', 'Faded stamped $ and a sewn-on patch', 'Green eyes, sly look']),
    ('p3', 'Ching', 'Cash register', ['Red enamel with brass trim and scrolls', 'Round typewriter keys with labels', 'Eyes peering from behind the display glass', 'Side crank and a curling receipt']),
]
tiles = ''.join(f"""<div><div class="tile"><img src="{img(f + '_t.jpg')}"></div><p class="nm">{n} <span class="ob">{o}</span></p><ul class="det">{''.join(f'<li>{d}</li>' for d in ds)}</ul></div>""" for f, n, o, ds in crew)
pages.append(page('02', 'Characters', 'Meet the crew, in full detail', f"""
<div class="shot">{'<img src="' + img('crew.jpg') + '">'}<div class="cap mint">Test render · the four launch characters</div></div>
<div class="crew4">{tiles}</div>
<p class="note" style="margin-top:12pt">Shared parts give the crew one family look: glossy eyes with eyelids, the burglar mask, tapered rubber-hose arms that crease at elbows and knees, white gloves and sneakers. A soft edge light keeps every player readable against the town.</p>
""", 3))

# ---------------------------------------------------------------- 3 town
pages.append(page('03', 'The world', 'Cartoon Downtown, street by street', f"""
<div class="shot"><img src="{img('street.jpg')}"><div class="cap gold">Gold Bar Blvd, the canal and Royalty Row · test render</div></div>
<div class="zoom">
 <div class="tile"><img src="{img('z1.jpg')}"><div class="cap">Café terrace + rooms</div></div>
 <div class="tile"><img src="{img('z2.jpg')}"><div class="cap">Puddle reflection</div></div>
 <div class="tile"><img src="{img('z3.jpg')}"><div class="cap">Rowboat + ripples</div></div>
</div>
<div class="grid g4" style="margin-bottom:0">
 {card('Buildings', 'No two the same', 'Rooms behind every window, arched windows, corner turrets, dormers, antennas, mossy tiles and plaster that varies house to house.', 'gold')}
 {card('Street', 'Lived in', 'Café tables and parasols, a bicycle, WANTED posters, a fruit stall, pigeons, puddles, fallen petals and moss between the stones.', 'gold')}
 {card('Canal', 'Water that reflects', 'A proper rowboat with seats and oars, mooring posts, ripples round ducks and posts, foam at the walls, lily pads.', 'gold')}
 {card('Nature', 'Lots of life', 'Sunflowers with veined leaves (some droop, some look away), finer grass, trees, ivy and window boxes.', 'gold')}
</div>
""", 4))

# ---------------------------------------------------------------- 4 moods
pages.append(page('04', 'Mood', 'Same street, two moods', f"""
<div class="shot"><img src="{img('hero.jpg')}"><div class="cap gold">Most of the match · golden afternoon</div></div>
<div class="shot" style="margin-top:9pt"><img src="{img('rush.jpg')}"><div class="cap red">Vault Rush · dusk, lanterns on, windows lit</div></div>
<div class="grid g3" style="margin-top:10pt;margin-bottom:0">
 {card('Readability', 'Loot pops out', 'The deed, cash and the crew use the brightest colours on screen. The town stays softer.', 'mint')}
 {card('Finale', 'The light tells time', 'When Vault Rush starts, the sun drops, lamps switch on and the sky turns pink. No banner needed.', 'mint')}
 {card('Depth', 'Soft background', 'Focus blur, haze and a painted far town keep the eye on the chase. Grain and grade change per mood.', 'mint')}
</div>
""", 5))

# ---------------------------------------------------------------- 5 comparison
pages.append(page('06', 'How we got here', 'From flat mock to full detail', f"""
<div class="grid g2" style="margin-bottom:12pt">
 <div>{shot('ref.png', 'Your reference · not ours', 'red')}<p class="note">Credit: @TokenGremlin on X, via a repost by @moujazai. Shown only to discuss direction.</p></div>
 <div>{shot('chunky.png', 'v6 plan · flat cartoon', 'gold')}<p class="note">The current plan: flat shapes and thick outlines.</p></div>
</div>
{shot('crew.jpg', 'This mock · full detail', 'mint')}
<h2 style="margin-top:14pt">What we took from the reference, and what we kept</h2>
<div class="grid g2" style="margin-bottom:0">
 <div class="card"><div class="tag gold">Taken</div><p class="cb"><b>Warm low sun</b> with long shadows and haze. <b>Density</b>: flowers, props and plants in every gap. <b>Rich surfaces</b>: plaster, stone, burlap and enamel you can almost touch. <b>A landmark</b> at the end of the street.</p></div>
 <div class="card"><div class="tag mint">Kept from v6</div><p class="cb"><b>The cartoon crew</b>, the money puns, the street colours and the bright loot. The reference is semi-realistic; we stay stylized so the characters never look pasted into the world.</p></div>
</div>
""", 7))

# ---------------------------------------------------------------- 6 making it real
pages.append(page('07', 'Making it real', 'From still frames to a game', f"""
<p class="intro">These images are real-time 3D, but they were rendered one frame at a time. The game must draw them 60 times a second for up to six players. Here is what carries over and what is still to build.</p>
<div class="grid g2">
 <div class="card"><div class="tag mint">Carries over</div><p class="cb">The method: models, textures and town layout generated by code. Every part in these renders (facade kit, cobbles, sunflowers, the crew) becomes a Blender Python or Godot script.</p></div>
 <div class="card"><div class="tag red">Not shown yet</div><p class="cb">The full animation set (only a 3-second run test exists), effects (cash bursts, dust, alarm lights), the HUD, and the other three street blocks.</p></div>
</div>
<h2>How Godot 4 keeps it fast</h2>
<div class="grid g3">
 {card('Batching', 'Repeated parts drawn once', 'Cobbles, roof tiles, flowers and leaves are drawn in batches of thousands, as in these renders.', 'gold')}
 {card('Distance', 'Simpler far away', 'Far buildings swap to low-detail versions. Detail lives where the camera is.', 'gold')}
 {card('Light', 'Baked town lighting', 'The town does not move, so its light and shadows are baked. Only players and loot are lit live.', 'gold')}
 {card('Presets', 'Low, Medium, High', 'Low drops grass, reflections and focus blur. Medium must hold 60 fps on Steam Deck.', 'gold')}
 {card('Water', 'Cheaper reflections', 'Screen-space reflections for canal and puddles instead of the extra renders used here.', 'gold')}
 {card('Rooms', 'Fake interiors', 'Rooms behind windows are one shader trick, not real geometry, so a whole street of them is cheap.', 'gold')}
</div>
<div class="dark">
 <p class="ct">Honest note</p>
 <p class="cb">This is the target, not a promise for the first playable build. Early builds will use simpler versions of the same models. Detail goes in step by step, and every step is checked at the Look Gate for speed and readability before the next.</p>
</div>
""", 8))

# ---------------------------------------------------------------- 7 cost + decision
pages.append(page('08', 'Decision', 'What it costs, and your call', f"""
<h2>Art and polish time</h2>
<div style="margin-bottom:5pt;font-size:7.4pt;font-weight:700">v6 flat cartoon</div>
<div class="bar" style="width:36%;margin-bottom:8pt"><div style="background:{GOLD};width:100%">~8 weeks</div></div>
<div style="margin-bottom:5pt;font-size:7.4pt;font-weight:700">Full detail (this mock)</div>
<div class="bar" style="width:100%;margin-bottom:14pt"><div style="background:{GOLD};width:36%">~8 weeks</div><div style="background:{MINT};width:64%">+ ~14 weeks: world kit, crew + animation, lighting, polish, speed</div></div>
<table style="margin-bottom:14pt">
 <tr><th>Option</th><th>Look</th><th>Extra time</th><th>Players see</th><th>Risk</th></tr>
 <tr><td>A · v6 flat</td><td>Flat, bold, clean</td><td>None</td><td>Simple, readable</td><td>Looks cheap next to other games</td></tr>
 <tr class="pick"><td>B · Full detail ★</td><td>This mock</td><td>~14 weeks</td><td>A rich, lively town</td><td>Speed and scope, handled by presets and the Look Gate</td></tr>
 <tr><td>C · Semi-realistic</td><td>Like the reference</td><td>4+ months</td><td>Pretty, but busy</td><td>Clashes with the cartoon crew; likely needs an artist</td></tr>
</table>
<div class="grid g2">
 {card('Risk', 'Busy screen', 'Keep lanes clear, loot brightest, a rim light on players. Tested with 6 players at the Look Gate.', 'red')}
 {card('Risk', 'Speed on Steam Deck', 'Batching, baked light and presets. Medium must hold 60 fps or detail comes out.', 'red')}
</div>
<div class="dark" style="margin-bottom:14pt">
 <p class="ct">What I think</p>
 <p class="cb" style="font-size:9pt;line-height:13pt">Go with <b style="color:{GOLD}">B</b>. The renders show that code-made art can reach this level, and the store page and trailer will sell far better with it. Budget the extra ~14 weeks honestly (the polish pass in this version adds about 2), and add detail in steps, so the game is always playable and fast.</p>
</div>
<div class="card" style="background:#fff1c2">
 <div class="tag red">Your call</div>
 <p class="ct">Should the full-detail look replace the v6 look?</p>
 <p class="cb">If yes, I update the build spec (art rules, Look Gate checks, quality presets, a longer art phase) and make plan v7 with these images. Week counts are rough guesses for one developer with Claude.</p>
</div>
""", 9))

# ---------------------------------------------------------------- polish pass (before / after)
pages.insert(1, page('01', 'What changed', 'The polish pass: six upgrades', f"""
<div class="grid g2" style="margin-bottom:12pt">
 <div>{shot('ba_old.jpg', 'Before · first full-detail mock', 'red')}</div>
 <div>{shot('ba_new.jpg', 'After · this version', 'mint')}</div>
</div>
<div class="grid g3" style="margin-bottom:0">
 {card('1 · Light', 'Light that bounces', 'The town is captured into a light probe, so walls tint what stands near them. Edge light on the crew, sun shafts at dusk.', 'gold')}
 {card('2 · Crew', 'Finer characters', 'Tapered, creased limbs, woven cloth on masks and capes, chipped enamel on Vaultie, frayed rope on Sackett, stronger run poses.', 'gold')}
 {card('3 · Town', 'Variety + clutter', 'Rooms behind windows, turrets, dormers, arched windows, café terrace, bicycle, posters, stall, pigeons.', 'gold')}
 {card('4 · Ground', 'Ground with life', 'Puddles, moss, petals and leaves, finer grass, better sunflowers, a real rowboat, ripples and foam.', 'gold')}
 {card('5 · Camera', 'Camera finish', 'Motion blur on limbs and notes, painted look on the far town only, film grain and a colour grade per mood.', 'gold')}
 {card('6 · Motion', 'A first clip', 'A 3-second chase down Gold Bar Blvd with the crew running and cash flying (page 6).', 'gold')}
</div>
""", 2))

# ---------------------------------------------------------------- motion clip
strip = ''.join(f'<div class="tile" style="height:96pt"><img src="{img(f"fs{i}.jpg")}"></div>' for i in range(6))
pages.insert(5, page('05', 'In motion', 'A first moving test', f"""
<div class="shot"><img src="{img('fs_big.jpg')}"><div class="cap gold">Frame from the 3-second clip · 24 fps</div></div>
<div class="grid g3" style="margin:12pt 0 12pt;gap:9pt">{strip}</div>
<div class="grid g2" style="margin-bottom:0">
 <div class="card"><div class="tag mint">What it shows</div><p class="cb">Oinkers runs at the camera with the deed while Vaultie chases. Legs and arms swing, the cape waves, the coin wobbles, cash flies out and lands on the cobbles. The camera backs away and focus follows the runner.</p></div>
 <div class="card"><div class="tag red">What it is not</div><p class="cb">Not game footage. The poses are made by code per frame, with no hand-made animation yet. It proves the models hold up in motion. The clip is sent as a separate MP4 file.</p></div>
</div>
""", 6))

jobs = []
for i, body in enumerate(pages):
    h = os.path.join(D, f'p{i + 1}.html')
    open(h, 'w').write(f'<!doctype html><html><head><meta charset="utf-8"><style>{CSS}</style></head><body>{body}</body></html>')
    jobs.append({'html': h, 'pdf': os.path.join(D, f'p{i + 1}.pdf'), 'wpt': W, 'hpt': H})
json.dump(jobs, open(os.path.join(D, 'jobs.json'), 'w'))
subprocess.run(['node', os.path.join(D, '..', 'pdf', 'render.js'), os.path.join(D, 'jobs.json')], check=True, cwd=os.path.join(D, '..', 'look'))
out = pymupdf.open()
for j in jobs:
    out.insert_pdf(pymupdf.open(j['pdf']))
out.set_metadata({'title': 'Steal Estate - Full-detail Look (mock)'})
out.save(OUT, garbage=4, deflate=True)
for i, p in enumerate(out):
    p.get_pixmap(dpi=70).save(os.path.join(D, f'v{i + 1}.png'))
print('pages', len(out))
