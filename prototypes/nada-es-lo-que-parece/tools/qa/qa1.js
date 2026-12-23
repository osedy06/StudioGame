// PROTOTYPE - NOT FOR PRODUCTION (automated play-test, run with node from /tmp/qa)
const { open } = require('./lib');
(async () => {
  const { b, p, errs, shot } = await open();
  const E = (f, a) => p.evaluate(f, a);
  const log = (...a) => console.log(...a);
  log('start', await E(() => game.state()));
  // talk to everyone in the plaza
  for (const id of ['marta', 'tobias', 'lia', 'bruno', 'capa']) {
    const r = await E((id) => { const n = game.Z.npcs.find(n => n.id === id); const w = qa.walk(n.x + 14, n.y + 2, 2000, 8); game.tap('KeyE'); game.step(1); const talk = !!game.S.talk; const lines = qa.talkLog(); const menu = game.S.menu && game.S.menu.title; if (game.S.menu) { game.tap('Escape'); game.step(1); } return { w, talk, lines, menu }; }, id);
    log(id, JSON.stringify(r).slice(0, 600));
  }
  await shot('q1_plaza');
  // read the well, signs; rest at the inn
  for (const id of ['pozo', 'cartelSur', 'cartelEste', 'cartelNorte', 'posada', 'cofre']) {
    const r = await E((id) => { const t = game.Z.things.find(t => t.id === id); const w = qa.walk(t.x, t.y + 6, 2500, 10); game.tap('KeyE'); game.step(1); const lines = qa.talkLog(); qa.closeTalk(); return { w, lines, rest: game.P.rest.id }; }, id);
    log(id, JSON.stringify(r).slice(0, 400));
  }
  // to the forest
  log('to forest', await E(() => qa.walk(43 * 16, 16 * 16 + 8, 4000, 4)));
  await shot('q1_forest_in');
  for (const id of ['nico', 'emi']) {
    const r = await E((id) => { game.P.hp = 99; const n = game.Z.npcs.find(n => n.id === id); const w = qa.walk(n.x + 14, n.y + 2, 6000, 8); game.tap('KeyE'); game.step(1); return { w, lines: qa.talkLog() }; }, id);
    log(id, JSON.stringify(r).slice(0, 500));
  }
  log('camp rest', await E(() => { const t = game.Z.things.find(t => t.id === 'campamento'); const w = qa.walk(t.x, t.y + 6, 3000, 10); game.tap('KeyE'); game.step(1); qa.closeTalk(); return { w, rest: game.P.rest }; }));
  // gather a node
  log('gather', await E(() => { const nd = game.Z.nodes[1]; const w = qa.walk(nd.x, nd.y + 10, 5000, 10); const before = { ...game.P.inv }; game.tap('KeyE'); game.step(1); return { w, before, after: game.P.inv }; }));
  // reachability of every important spot in the forest
  log('reach', await E(() => { const spots = { claro: [25 * 16 + 8, 8], mina: [60 * 16, 11 * 16 + 2], grove: [7 * 16, 40 * 16 + 10], camp: [41 * 16, 37 * 16], meadow: [20 * 16, 28 * 16], plazaExit: [4, 21 * 16 + 8] }; const out = {}; for (const [k, [x, y]] of Object.entries(spots)) out[k] = Math.round(qa.path(x, y).miss); return out; }));
  log('closed', await E(() => game.WORLD.closed));
  log('errors', errs.slice(0, 5));
  await b.close();
})();
