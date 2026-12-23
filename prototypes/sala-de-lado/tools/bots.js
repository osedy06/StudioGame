// PROTOTYPE - NOT FOR PRODUCTION
// Automatic players. "masher" only walks up and presses attack; "reader" watches the warnings, reacts late like
// a person (0.2 s) and dodges, jumps or meets the blade; "tour" walks the whole room from start to chest.
const { chromium } = require('playwright'), path = require('path');
(async () => {
  const N = +process.argv[2] || 12, b = await chromium.launch(), p = await b.newPage({ viewport: { width: 640, height: 360 } }); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('file://' + path.resolve(__dirname, '../sala-de-lado.html')); await p.waitForFunction('window.READY');
  const r = await p.evaluate(N => {
    window.HOLD = true; const res = {}, now = () => G.time;
    const fight = (seed, brain) => { rnd = seeded(seed); newGame(); G.scene = 'play'; G.check = 1; G.hero.spawn(1440, 460); G.bats.forEach(b => b.dead = true); const hist = [], mem = {}; let n = 0;
      IN.bot = () => { const B = G.bones, h = G.hero; hist.push({ st: B.st, move: B.move, t: B.t, dx: B.x - h.x, bf: B.face, guard: B.guarding, by: B.y }); return brain(hist[Math.max(0, hist.length - 24)], h, mem, n++); };
      let i = 0; for (; i < 120 * 240 && !G.bones.dead && !G.hero.dead; i++) tick(); return { win: G.bones.dead, t: +(i / 120).toFixed(0), hearts: G.hero.hp, left: G.bones.hp, ...G.stats }; };
    const masher = (s, h, m, n) => ({ right: s.dx > 40, left: s.dx < -40, hit: n % 12 < 6 });
    const reader = (s, h, m, n) => { const k = {}, d = Math.sign(s.dx) || 1, ad = Math.abs(s.dx), toward = d > 0 ? 'right' : 'left', away = d > 0 ? 'left' : 'right', M = BC.moves[s.move], w = M && M.wind * (G.bones.second ? BC.speed2 : 1), press = (key, id) => { if (m.id !== id) { m.id = id; m.until = n + 14; m.key = key; } };
      const id = s.move + Math.round(now() - s.t);
      if (s.st === 'wind' && s.t > w - 0.3 && ad < 150) { if (s.move === 'bash') { k[away] = 1; press('dash', id); } else if (s.move === 'thrust') press('jump', id); else if (s.move === 'upper') { k[away] = 1; press('dash', id); } else { k[toward] = 1; if (s.t > w - 0.2) press('dash', id); } }
      else if (s.st === 'leap' && s.by > 380 && G.bones.vy > 0) press('jump', id);
      else if (['rest', 'stun', 'flinch'].includes(s.st) || (s.bf === d && !s.guard && ad < 70)) { if (ad > 48) k[toward] = 1; else { if (h.face !== d) k[toward] = 1; k.hit = n % 40 < 8; } }
      else if (ad < 95 && ['stance', 'walk'].includes(s.st)) k[away] = 1; else if (ad > 140) k[toward] = 1;
      if (m.until > n) k[m.key] = 1; return k; };
    for (const [name, f] of [['masher', masher], ['reader', reader]]) res[name] = Array.from({ length: N }, (_, i) => fight(i + 1, f));
    // the whole room, with the real jumps
    rnd = seeded(77); newGame(); G.scene = 'play'; G.god = true; const log = []; const go = (n, k = {}) => { IN.bot = () => k; for (let i = 0; i < n; i++) tick(); };
    const walk = (x, lim = 900) => { let i = 0; while (Math.abs(G.hero.x - x) > 4 && i++ < lim) go(1, { [x > G.hero.x ? 'right' : 'left']: 1 }); go(12); };
    const leap = (x, hold = 40, second = 0) => { const d = () => ({ [x > G.hero.x ? 'right' : 'left']: Math.abs(x - G.hero.x) > 4 ? 1 : 0 }); go(1); for (let i = 0; i < hold; i++) go(1, { ...d(), jump: 1 }); if (second) { go(2, d()); for (let i = 0; i < 40; i++) go(1, { ...d(), jump: 1 }); } let i = 0; do go(1, d()); while (!G.hero.ground && i++ < 200); go(10); };
    const mark = n => log.push(n + ' ' + Math.round(G.hero.x) + ',' + Math.round(G.hero.y));
    walk(330); leap(300); mark('ledge1'); leap(170); mark('try chest with one jump'); walk(530); leap(626); mark('pillar1'); walk(648); leap(730); mark('pillar2'); walk(748); leap(840); mark('floor2'); walk(885); leap(925); mark('step'); leap(985); mark('ledge2'); leap(1065); mark('wall'); walk(1212); go(60); mark('lantern'); log.push('checkpoint ' + G.check);
    walk(1450); go(300); G.hero.spawn(1450, 460); G.bones.hp = 1; G.bones.shield = false; G.bones.go('stun', 'stun'); G.hero.struck.clear(); G.bones.takeHit(G.hero); go(700); log.push('gates ' + G.gate); walk(2170); mark('relic'); log.push('double ' + G.hero.canDouble); go(200);
    walk(1230); leap(1210); mark('back1'); leap(1146); mark('back2'); if (G.hero.y > 340) leap(1215); mark('back3'); walk(1180); leap(1100); mark('wall back'); walk(985); walk(812); leap(730); mark('p2'); walk(710); leap(626); mark('p1'); walk(604); leap(520); mark('floor1'); walk(345); leap(300); mark('ledge'); leap(150, 30, 1); mark('chest ledge'); walk(100); go(400); log.push('scene ' + G.scene + ' chest ' + (G.chest > 0)); res.tour = log; return res; }, N);
  for (const k of ['masher', 'reader']) { console.log(k, 'wins', r[k].filter(x => x.win).length + '/' + N); r[k].forEach(x => console.log('  ', JSON.stringify(x))); } console.log(r.tour.join('\n')); console.log('errors', errs); await b.close();
})();
