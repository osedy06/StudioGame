// PROTOTYPE - NOT FOR PRODUCTION (automated play-test, run with node from /tmp/qa)
const { open, URL } = require('./lib');
(async () => {
  let { b, p, errs, shot } = await open();
  const E = (f, a) => p.evaluate(f, a);
  // feathers: place one in the world (F) and one on the map
  console.log('feather', JSON.stringify(await E(() => {
    qa.walk(22 * 16, 19 * 16, 800, 6); game.tap('KeyF'); game.step(1); const asked = !!game.S.input; game.type('aqui empece'); game.step(1); game.tap('Enter'); game.step(1);
    game.tap('KeyM'); game.step(1); const map = game.S.panel; game.hold('ArrowUp', true); game.step(30); game.hold('ArrowUp', false); game.tap('KeyF'); game.step(1); game.type('rocas al norte'); game.step(1); game.tap('Enter'); game.step(5);
    return { asked, map, feathers: game.P.feathers.map(f => [f.zone, f.x, f.y, f.text, f.life]) };
  })));
  await shot('q4_map');
  // read the world feather
  console.log('readfeather', JSON.stringify(await E(() => { game.tap('KeyM'); game.step(2); const f = game.P.feathers[0]; qa.walk(f.x, f.y + 6, 300, 4); game.tap('KeyE'); game.step(1); const t = game.S.talk && game.S.talk.pages[0].lines; qa.closeTalk(); return t; })));
  await E(() => { game.go('bosque', 32, 344); game.P.hp = 99; qa.walk(20 * 16, 21 * 16, 2000, 6); });
  const fogBefore = await E(() => { syncFog(); return Object.fromEntries(Object.entries(game.P.maps).map(([k, v]) => [k, [v.split('2').length - 1, v.split('1').length - 1]])); });
  console.log('fog before', JSON.stringify(fogBefore));
  // combat: slimes, the critter, a lying bunny
  console.log('combat', JSON.stringify(await E(() => {
    const out = {}; game.P.hp = 99;
    const sl = game.Z.enemies.find(e => e.kind === 'slime' && !e.gone); qa.walk(sl.x, sl.y, 2000, 18); let k = 0;
    while (!sl.gone && k++ < 40) { const h = game.S.hero; h.dir = Math.abs(sl.x - h.x) > Math.abs(sl.y - h.y) ? (sl.x < h.x ? 1 : 2) : (sl.y < h.y ? 3 : 0); game.tap('Space'); game.step(22); }
    out.slime = sl.gone; out.drops = game.Z.drops.length; game.step(60); out.esencia = game.P.inv.esencia;
    const cr = game.Z.enemies.find(e => e.kind === 'critter'); qa.walk(cr.x - 20, cr.y, 2000, 6); game.step(10); out.critterState = cr.state; game.S.hero.dir = 2; game.tap('Space'); game.step(2); out.critterTalk = game.S.talk && game.S.talk.name; out.critterLines = qa.talkLog();
    const bu = game.Z.enemies.find(e => e.kind === 'bunny' && e.lies && !e.gone); if (bu) { qa.walk(bu.x - 16, bu.y, 2000, 4); game.S.hero.dir = 2; game.tap('Space'); game.step(2); out.bunny = bu.state; }
    return out;
  })));
  await E(() => game.step(30)); await shot('q4_bunny');
  // die: drop hp to 1 and get hurt
  console.log('death', JSON.stringify(await E(() => {
    const w0 = JSON.stringify(game.WORLD.queen.answer) + JSON.stringify(game.WORLD.closed) + JSON.stringify(game.WORLD.homes.marta);
    game.P.hp = 1; game.S.hero.inv = 0; hurt(1, game.S.hero.x + 5, game.S.hero.y); game.step(120); const fallen = !!game.S.fallen; game.tap('KeyE'); game.step(1);
    const w1 = JSON.stringify(game.WORLD.queen.answer) + JSON.stringify(game.WORLD.closed) + JSON.stringify(game.WORLD.homes.marta);
    const lines = qa.talkLog();
    return { fallen, n: game.P.n, deaths: game.P.deaths, zone: game.Z.id, at: [Math.round(game.S.hero.x), Math.round(game.S.hero.y)], rest: game.P.rest.id, hp: game.P.hp, changed: w0 !== w1, w0, w1, lines, feathers: game.P.feathers.map(f => f.life) };
  })));
  await E(() => game.step(10)); await shot('q4_woke');
  const fogAfter = await E(() => { syncFog(); return Object.fromEntries(Object.entries(game.P.maps).map(([k, v]) => [k, [v.split('2').length - 1, v.split('1').length - 1]])); });
  console.log('fog after', JSON.stringify(fogAfter));
  await E(() => { game.go('plaza', 22 * 16, 19 * 16); game.tap('KeyM'); game.step(2); });
  await shot('q4_map_after_death');
  await E(() => { game.tap('KeyM'); game.step(2); });
  // forge and growth
  console.log('forge', JSON.stringify(await E(() => {
    game.P.inv.hierro = 8; game.P.inv.cristal = 4; game.P.inv.esencia = 4; game.P.gear.dur = 3; const n = game.Z.npcs.find(n => n.id === 'bruno'); qa.walk(n.x + 14, n.y + 2, 2000, 8); game.tap('KeyE'); game.step(1); qa.talkLog();
    const items = game.S.menu && game.S.menu.items.map(i => i.label); game.tap('Enter'); game.step(1); qa.closeTalk(); const dur1 = game.P.gear.dur;
    game.tap('KeyE'); game.step(1); qa.talkLog(); game.tap('ArrowDown'); game.step(1); game.tap('Enter'); game.step(1); qa.closeTalk();
    game.tap('KeyE'); game.step(1); qa.talkLog(); game.tap('ArrowDown'); game.step(1); game.tap('ArrowDown'); game.step(1); game.tap('Enter'); game.step(1); qa.closeTalk();
    return { items, dur1, gear: game.P.gear, inv: game.P.inv };
  })));
  console.log('growth', JSON.stringify(await E(() => { const pts = game.P.points; game.tap('KeyC'); game.step(1); game.tap('ArrowDown'); game.step(1); game.tap('Enter'); game.step(1); const r = { pts, after: game.P.points, stats: game.P.stats, panel: game.S.panel }; return r; })));
  await shot('q4_growth');
  await E(() => { game.tap('KeyC'); game.step(1); game.tap('KeyQ'); game.step(1); });
  await shot('q4_notebook');
  await E(() => { game.tap('KeyQ'); game.step(1); syncFog(); saveGame(); });
  const saved = await E(() => ({ n: game.P.n, feathers: game.P.feathers.length, notes: game.P.notes.length, gear: game.P.gear.sword }));
  // reload and continue
  await p.goto(URL + '?manual=1'); await p.waitForFunction(() => window.game && game.scene === 'title');
  await shot('q4_title_continue');
  const cont = await p.evaluate(() => { game.tap('Enter'); game.step(2); return { scene: game.scene, n: game.P.n, feathers: game.P.feathers.length, notes: game.P.notes.length, gear: game.P.gear.sword, zone: game.Z.id }; });
  console.log('save', JSON.stringify(saved), 'loaded', JSON.stringify(cont));
  // ending: all three bosses
  console.log('ending', await p.evaluate(() => { game.P.bosses.reina = true; game.P.bosses.bestia = true; game.P.bosses.caballero = true; checkEnding(); game.step(200); const s1 = game.scene; game.step(700); return s1; }));
  await shot('q4_ending');
  console.log('errors', errs.slice(0, 5));
  await b.close();
})();
