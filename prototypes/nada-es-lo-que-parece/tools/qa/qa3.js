// PROTOTYPE - NOT FOR PRODUCTION (automated play-test, run with node from /tmp/qa)
const { open } = require('./lib');
(async () => {
  const { b, p, errs, shot } = await open();
  const E = (f, a) => p.evaluate(f, a);
  // ---- the mine: lantern, holes, fake wall, ladder to the well, then the knight's door ----
  const mine = await E(() => {
    game.go('bosque', 32, 344); game.P.hp = 99; const out = {};
    out.toMine = qa.walk(60 * 16, 11 * 16, 9000, 4); game.P.hp = Math.max(game.P.hp, 3);
    out.zone = game.Z.id; if (out.zone !== 'mina') return out;
    const ped = game.Z.things.find(t => t.id === 'farol'); out.reachPedestal = Math.round(qa.path(ped.x, ped.y + 10).miss);
    out.walkPed = qa.walk(ped.x, ped.y + 12, 9000, 8); out.hpAtPed = game.P.hp; out.fallen = !!game.S.fallen;
    game.tap('KeyE'); game.step(1); out.lantern = game.P.gear.lantern; qa.closeTalk();
    // escalera is past the fake wall
    const esc = game.Z.things.find(t => t.id === 'escalera'); out.reachEsc = Math.round(qa.path(esc.x, esc.y + 8).miss);
    game.P.hp = 5; out.walkEsc = qa.walk(esc.x, esc.y + 8, 6000, 8); game.tap('KeyE'); game.step(2); out.after = game.Z.id + ' ' + Math.round(game.S.hero.x) + ',' + Math.round(game.S.hero.y); qa.closeTalk();
    return out;
  });
  console.log('mine', JSON.stringify(mine));
  await shot('q3_well_exit');
  // the well now leads down
  const well = await E(() => { const t = game.Z.things.find(t => t.id === 'pozo'); qa.walk(t.x, t.y + 8, 2000, 10); game.tap('KeyE'); game.step(1); const lines = qa.talkLog(); const m = game.S.menu && game.S.menu.items.map(i => i.label); if (game.S.menu) { game.tap('Enter'); game.step(2); } return { lines, m, zone: game.Z.id }; });
  console.log('well', JSON.stringify(well));
  // holes: walk into one without the lantern and with it
  const holes = await E(() => { game.go('mina', 26 * 16 + 8, 17 * 16); game.P.hp = 5; const h = game.Z.holes[0]; game.S.hero.x = h.x - 12; game.S.hero.y = h.y; game.hold('ArrowRight', true); game.step(20); game.hold('ArrowRight', false); game.step(1); return { hp: game.P.hp, x: Math.round(game.S.hero.x), y: Math.round(game.S.hero.y), hole: [h.x, h.y] }; });
  console.log('holes', JSON.stringify(holes));
  // lantern on/off and the grove secret, the capa
  await E(() => { game.go('mina', 26 * 16 + 8, 17 * 16); game.step(30); });
  await shot('q3_mine_lantern');
  await E(() => { game.tap('KeyL'); game.step(30); });
  await shot('q3_mine_dark');
  await E(() => { game.tap('KeyL'); game.step(2); game.go('bosque', 8 * 16, 34 * 16); game.step(40); });
  await shot('q3_grove_secret');
  const grove = await E(() => { const out = {}; out.walk = qa.walk(7 * 16, 40 * 16 + 14, 3000, 8); game.tap('KeyE'); game.step(1); out.lines = qa.talkLog(); out.bonus = game.P.bonus; out.cristal = game.P.inv.cristal; return out; });
  console.log('grove', JSON.stringify(grove));
  const capa = await E(() => { game.go('plaza', 10 * 16 + 4, 26 * 16); game.P.time = 0.8; const n = game.Z.npcs.find(n => n.id === 'capa'); qa.walk(n.x + 14, n.y + 2, 800, 8); game.step(10); game.tap('KeyE'); game.step(1); return { seen: capaSeen(n), name: game.S.talk && game.S.talk.name }; });
  console.log('capa', JSON.stringify(capa));
  await shot('q3_capa');
  const capa2 = await E(() => { const lines = qa.talkLog(); const t = game.Z.things.find(t => t.id === 'cofre'); qa.walk(t.x, t.y + 8, 800, 8); game.tap('KeyE'); game.step(1); const c = qa.talkLog(); return { lines, chest: c, bonus: game.P.bonus, key: game.P.inv.llave }; });
  console.log('capa2', JSON.stringify(capa2));
  await E(() => game.step(20)); await shot('q3_plaza_night');
  console.log('errors', errs.slice(0, 5));
  await b.close();
})();
