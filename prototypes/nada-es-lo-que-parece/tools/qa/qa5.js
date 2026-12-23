// PROTOTYPE - NOT FOR PRODUCTION (automated play-test)
const { open } = require('./lib');
const fs = require('fs');
(async () => {
  const { b, p, errs } = await open();
  await p.addScriptTag({ content: fs.readFileSync('/tmp/qa/human.js', 'utf8') });
  const res = await p.evaluate(() => {
    const out = {};
    function creature(kind, opts, zone, x, y, runs) {
      const rows = [];
      for (let r = 0; r < runs; r++) {
        game.P.hp = maxHearts(); game.P.gear.dur = swordMax(); game.go(zone, x, y); game.Z.enemies = []; game.Z.drops = [];
        const e = makeEnemy(kind, x + 50, y, opts); game.Z.enemies.push(e); human.reset(); let k = 0; const hp0 = game.P.hp;
        if (kind === 'bunny') { e.state = 'beast'; e.hp = 10; e.maxhp = 10; e.size = 16; e.dmg = 2; e.slamT = 1.2; }
        while (!e.gone && !game.S.fallen && k < 60 * 60) { human.step(null, e.state === 'flee' ? null : e); k++; if (e.kind === 'wolf' && e.lies && e.state === 'flee') break; }
        human.release(); rows.push({ won: e.gone || e.state === 'flee', secs: +(k / 60).toFixed(1), lost: hp0 - game.P.hp, fell: !!game.S.fallen });
        if (game.S.fallen) { game.S.fallen = null; }
      }
      return rows;
    }
    out.slime = creature('slime', {}, 'bosque', 20 * 16, 28 * 16, 3);
    out.skeleton = creature('skeleton', {}, 'mina', 30 * 16, 17 * 16, 3);
    out.wolfHonest = creature('wolf', { lies: false }, 'bosque', 20 * 16, 28 * 16, 3);
    out.wolfLiar = creature('wolf', { lies: true }, 'bosque', 20 * 16, 28 * 16, 3);
    out.bunnyBeast = creature('bunny', { lies: true }, 'bosque', 20 * 16, 28 * 16, 3);
    out.stump = creature('stump', { lies: true }, 'bosque', 20 * 16, 28 * 16, 3);
    out.bat = creature('bat', {}, 'mina', 30 * 16, 17 * 16, 3);
    // the same fights hammering the button, never dodging: this should stop working
    human.P.style = 'masher';
    for (const [k, kind, o, z, x, y] of [['M slime', 'slime', {}, 'bosque', 320, 448], ['M skeleton', 'skeleton', {}, 'mina', 480, 272], ['M wolfHon', 'wolf', { lies: false }, 'bosque', 320, 448], ['M bunnyB', 'bunny', { lies: true }, 'bosque', 320, 448], ['M stump', 'stump', { lies: true }, 'bosque', 320, 448], ['M bat', 'bat', {}, 'mina', 480, 272]]) out[k] = creature(kind, o, z, x, y, 3);
    human.P.style = 'learned';
    // the queen, knowing the order, dodging like a person
    const q = [];
    for (let r = 0; r < 3; r++) {
      game.P.hp = maxHearts(); game.P.bosses.reina = false; game.go('cripta', 213, 210); human.reset(); let k = 0; const B = game.Z.boss; const ans = game.WORLD.queen.answer;
      while (!B.won && !game.S.fallen && k < 60 * 180) { const f = B.flames.find(f => f.id === ans[B.done.length]); const h = game.S.hero; const d = Math.hypot(f.x - h.x, f.y + 14 - h.y); if (d < 14) { game.hold('KeyE', true); human.step(null, null); } else { game.hold('KeyE', false); human.step({ x: f.x, y: f.y + 14 }, null); } k++; }
      game.hold('KeyE', false); human.release(); q.push({ won: B.won, secs: +(k / 60).toFixed(1), lost: maxHearts() - game.P.hp, fell: !!game.S.fallen }); game.S.fallen = null; game.S.talk = null;
    }
    out.queen = q;
    // the beast, knowing the good bells
    const bt = [];
    for (let r = 0; r < 3; r++) {
      game.P.hp = maxHearts(); game.P.bosses.bestia = false; game.go('claro', 213, 214); human.reset(); let k = 0; const B = game.Z.boss; let mode = 'bell', bell = null, waitT = 0;
      while (!B.dead && !game.S.fallen && k < 60 * 240) {
        k++; const h = game.S.hero;
        if (B.state === 'stun') { human.step(null, { x: B.x, y: B.y - 4 }); continue; }
        if (mode === 'bell') { const goods = B.bells.filter(bl => game.WORLD.bells.good.includes(bl.metal) && bl.cd <= 0); if (!goods.length) { human.step(null, null); continue; } bell = goods.sort((a, c) => Math.hypot(a.x - h.x, a.y - h.y) - Math.hypot(c.x - h.x, c.y - h.y))[0]; const d = Math.hypot(bell.x - h.x, bell.y + 14 - h.y); if (d > 8) human.step({ x: bell.x, y: bell.y + 14 }, null); else { game.tap('KeyE'); game.step(1); mode = 'away'; waitT = 0; } continue; }
        if (mode === 'away') { waitT++; human.step({ x: bell.x + (bell.x < 213 ? 50 : -50), y: bell.y + 30 }, null); if (waitT > 90) mode = 'bell'; }
      }
      human.release(); bt.push({ won: B.dead, secs: +(k / 60).toFixed(1), lost: maxHearts() - game.P.hp, fell: !!game.S.fallen }); game.S.fallen = null; game.S.talk = null;
    }
    out.beast = bt;
    // the knight, knowing the trick
    const kn = [];
    for (let r = 0; r < 3; r++) {
      game.P.hp = maxHearts(); game.P.bosses.caballero = false; game.go('espejo', 120, 212); human.reset(); let k = 0; const B = game.Z.boss;
      while (!B.dead && !game.S.fallen && k < 60 * 180) {
        k++; const c = B.cracks.find(c => !c.broken); if (!c) { human.step(null, null); continue; }
        const p = qa.path(426 - c.x, c.y).pts; const wp = p[Math.min(3, p.length - 1)] || [426 - c.x, c.y]; human.step({ x: wp[0], y: wp[1] }, null);
      }
      human.release(); kn.push({ won: B.dead, secs: +(k / 60).toFixed(1), lost: maxHearts() - game.P.hp, fell: !!game.S.fallen }); game.S.fallen = null; game.S.talk = null;
    }
    out.knight = kn;
    return out;
  });
  for (const [k, v] of Object.entries(res)) console.log(k.padEnd(11), v.map(r => `${r.won ? 'gana' : 'PIERDE'} ${r.secs}s -${r.lost}${r.fell ? ' CAYÓ' : ''}`).join(' | '));
  console.log('errors', errs.slice(0, 3));
  await b.close();
})();
