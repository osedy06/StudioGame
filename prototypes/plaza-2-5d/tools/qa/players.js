// Automatic players for the 2.5D plaza: "basher" only walks up and hits; "learner" reads the warnings
// with human-like delay and misses some. Usage: node players.js basher|learner fights [first-seed]
const { chromium } = require('playwright'), path = require('path'); const [, , kind, n = '6', s0 = '1'] = process.argv;
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage({ viewport: { width: 320, height: 180 } }); p.on('pageerror', e => { console.log('PAGEERR', e.stack); process.exit(1); });
  await p.goto('file://' + path.resolve(__dirname, '../../dist/robleda-en-2-5d.html') + '#qa'); await p.waitForFunction('window.READY', null, { timeout: 25000 });
  for (let i = 0; i < +n; i++) console.log(kind, await p.evaluate(([kind, sd]) => {
    if (G.mode === 'title') start(); restart(); seed = sd * 7919; let r = sd * 31 + 5; const R = () => (r = (r * 16807) % 2147483647) / 2147483647, L = { block: 0, dodge: 0, seen: {}, bad: 0 }; let st = '', react = 9, plan = null, tm = 0, prevHits = B.life;
    window.QA_INPUT = { x: 0, y: 0 }; for (; tm < 180 && !G.over; tm += 1 / 60) {
      const i = QA_INPUT, dx = B.p.x - H.p.x, dz = B.p.z - H.p.z, d = Math.hypot(dx, dz) || 1, cam = (x, z) => { i.x = x * Math.cos(G.yaw) - z * Math.sin(G.yaw); i.y = x * Math.sin(G.yaw) + z * Math.cos(G.yaw); }; i.x = i.y = 0; i.atk = i.dodge = false;
      if (B.state !== st) { st = B.state; L.seen[st] = (L.seen[st] || 0) + 1; react = .16 + R() * .16; plan = R() < .82; }
      react -= 1 / 60; const e = 1 / 60;
      if (kind === 'basher') { if (d > 2.9) cam(dx / d, dz / d); else if (R() < .12) i.atk = true; }
      else if (react < 0 && plan) {
        if (open()) { if (d > 3) cam(dx / d, dz / d); else if (R() < .2) i.atk = true; }
        else if (st === 'swipeUp' && B.t > (B.counter ? .32 : .46) && d < 5 || st === 'charge' && d < 6.5 || st === 'air' && B.after === 'land' && B.t > .4 && d < 4 || st === 'slamUp' && B.t > .72 && d < 5) { i.dodge = H.dodgeCd <= 0; cam(dz / d * (sd % 2 ? 1 : -1), -dx / d * (sd % 2 ? 1 : -1)); }
        else if (B.wave && Math.abs(d - .5 - B.wave.t * 9) < 1) { i.dodge = true; cam(dx / d, dz / d); }
        else if (d > 5.6) cam(dx / d, dz / d); else if (d < 4.4) cam(-dx / d, -dz / d); }
      tick(e); if (![B.p.x, B.p.z, B.y, H.p.x, H.p.y, H.p.z].every(Number.isFinite)) return 'NaN!'; if (Math.abs(H.p.y - groundAt(H.p.x, H.p.z)) > 3.5 || B.y < groundAt(B.p.x, B.p.z) - .4) L.bad++; }
    return JSON.stringify({ win: G.over && G.over.win, s: Math.round(tm), hearts: H.hearts, life: +B.life.toFixed(1), bad: L.bad, seen: L.seen });
  }, [kind, i + +s0]));
  await b.close();
})();
