// PROTOTYPE - NOT FOR PRODUCTION (automated play-test)
const { open } = require('./lib');
(async () => {
  const { b, p, errs, shot } = await open();
  const E = (f, a) => p.evaluate(f, a);
  await E(() => { game.P.n = 5; WORLD = genWorld(5); game.P.bonus = 95; game.P.hp = 99; });
  const beast = await E(() => {
    game.go('claro', 213, 214); game.step(5);
    const B = () => game.Z.boss; let hpLost = 0, rings = 0, swings = 0, t = 0; const hp0 = game.P.hp; const log = [];
    while (B() && !B().dead && t < 40) {
      const b = B(); const goods = b.bells.filter(bl => game.WORLD.bells.good.includes(bl.metal) && bl.cd <= 0);
      if (b.state === 'stun') {
        const w = qa.walk(b.x + (game.S.hero.x < b.x ? -16 : 16), b.y, 60, 6); game.S.hero.dir = game.S.hero.x < b.x ? 2 : 1;
        while (B() && B().state === 'stun') { game.tap('Space'); game.step(21); swings++; }
        continue;
      }
      if (!goods.length) { game.step(30); t += 0.5; continue; }
      const bl = goods.sort((a, c) => Math.hypot(a.x - game.S.hero.x, a.y - game.S.hero.y) - Math.hypot(c.x - game.S.hero.x, c.y - game.S.hero.y))[0];
      qa.walk(bl.x, bl.y + 14, 400, 6); game.tap('KeyE'); game.step(1); rings++; log.push(bl.metal + ':' + (B() ? B().state : 'gone'));
      qa.walk(bl.x + (bl.x < 213 ? 40 : -40), bl.y + 40, 40, 4); game.step(70); t += 2;
    }
    return { dead: !B() || B().dead, rings, swings, hits: B() ? B().hits : 'gone', hpLeft: game.P.hp, fallen: !!game.S.fallen, log: log.slice(0, 12), bossesFlag: game.P.bosses.bestia };
  });
  console.log('beast', JSON.stringify(beast));
  await E(() => game.step(240)); await shot('q2_beast_done');
  // bad bell test (fresh)
  const bad = await E(() => { game.P.bosses.bestia = false; game.go('claro', 213, 214); const b = game.Z.boss; const bl = b.bells.find(bl => !game.WORLD.bells.good.includes(bl.metal)); qa.walk(bl.x, bl.y + 14, 400, 6); game.tap('KeyE'); game.step(1); return { rage: b.rage, state: b.state, notices: game.S.notices.map(n => n.s) }; });
  console.log('badbell', JSON.stringify(bad));
  // sword does nothing outside stun
  const block = await E(() => { const b = game.Z.boss; b.rage = 0; b.state = 'sniff'; game.S.hero.x = b.x - 20; game.S.hero.y = b.y; game.S.hero.dir = 2; const h0 = b.hits; game.tap('Space'); game.step(2); return { hitsBefore: h0, hitsAfter: b.hits }; });
  console.log('block', JSON.stringify(block));
  // ---- the queen ----
  const queen = await E(() => {
    game.P.hp = 99; game.go('cripta', 213, 210); game.step(5);
    const B = () => game.Z.boss; const ans = game.WORLD.queen.answer; const log = [];
    // one wrong flame first
    const wrong = B().flames.find(f => f.id !== ans[0]);
    qa.walk(wrong.x, wrong.y + 14, 600, 6); game.hold('KeyE', true); game.step(60); game.hold('KeyE', false); game.step(1);
    log.push('wrong->rage ' + (B().rage > 0) + ' done ' + B().done.length);
    game.P.hp = 99;
    for (const id of ans) { const f = B().flames.find(f => f.id === id); const w = qa.walk(f.x, f.y + 14, 900, 6); game.hold('KeyE', true); let k = 0; while (B() && f.lit && k < 200) { game.step(1); k++; } game.hold('KeyE', false); game.step(1); log.push(id + ' lit=' + f.lit + ' walk=' + w.ok + ' hp=' + game.P.hp); if (game.S.fallen) break; }
    const won = B() && B().won; const lines = qa.talkLog(); game.step(500);
    return { log, won, lines, flag: game.P.bosses.reina, hp: game.P.hp, fallen: !!game.S.fallen };
  });
  console.log('queen', JSON.stringify(queen));
  // ---- the knight ----
  const knight = await E(() => {
    game.P.hp = 99; game.go('espejo', 120, 212); game.step(5);
    const B = () => game.Z.boss; const log = []; let guard = 0;
    while (B() && !B().dead && guard++ < 12) {
      const b = B(); const c = b.cracks.find(c => !c.broken); if (!c) break;
      const w = qa.walk(426 - c.x, c.y, 900, 3); game.step(20);
      log.push(`crack(${Math.round(c.x)},${Math.round(c.y)}) walk=${w.ok} knight=(${Math.round(b.x)},${Math.round(b.y)}) falls=${b.falls} hp=${game.P.hp}`);
      game.step(110);
    }
    const lines = qa.talkLog(); game.step(300);
    return { log, flag: game.P.bosses.caballero, hp: game.P.hp, bonus: game.P.bonus, lines };
  });
  console.log('knight', JSON.stringify(knight));
  console.log('ending', await E(() => { game.step(240); return game.scene; }));
  await shot('q2_end');
  console.log('errors', errs.slice(0, 5));
  await b.close();
})();
