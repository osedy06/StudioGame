// PROTOTYPE - NOT FOR PRODUCTION (automated play-test, run with node from /tmp/qa)
const { open } = require('./lib');
(async () => {
  const { b, p } = await open();
  console.log(await p.evaluate(() => {
    // re-derive the facts from the clue texts is hard; instead regenerate with a spy on factText/bellText inputs
    let bad = 0; const PS = perms(FLAME_IDS);
    const ft = factText, bt = bellText; let facts = [], bfacts = [];
    window.factText = (f, r) => { facts.push(f); return ft(f, r); }; window.bellText = (f) => { bfacts.push(f); return bt(f); };
    const combos = []; for (let i = 0; i < 4; i++) for (let j = i + 1; j < 4; j++) combos.push([BELLS[i], BELLS[j]]);
    for (let n = 0; n < 2000; n++) { facts = []; bfacts = []; const w = genWorld(n);
      const qs = PS.filter(o => facts.every(f => factHolds(f, o))); const bs = combos.filter(c => bfacts.every(f => bellHolds(f, c)));
      if (qs.length !== 1 || qs[0].join() !== w.queen.answer.join() || bs.length !== 1 || bs[0].slice().sort().join() !== w.bells.good.slice().sort().join()) bad++; }
    return 'bad worlds of 2000: ' + bad;
  }));
  await b.close();
})();
