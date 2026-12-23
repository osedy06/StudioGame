// PROTOTYPE - NOT FOR PRODUCTION (automated play-test, run with node from /tmp/qa)
const { open } = require('./lib');
(async () => {
  const { b, p, errs } = await open();
  const r = await p.evaluate(() => {
    const bad = []; const N = 300;
    for (let n = 0; n < N; n++) {
      WORLD = genWorld(n);
      // queen: exactly one order fits the three clues? (checked at generation; re-check text exists)
      const q = WORLD.queen; if (!q.clue.marta || !q.clue.bruno || !q.clue.tobias) bad.push([n, 'queenclue']);
      const combos = []; for (let i = 0; i < 4; i++) for (let j = i + 1; j < 4; j++) combos.push([BELLS[i], BELLS[j]]);
      if (WORLD.cracks.length < 4) bad.push([n, 'cracks', WORLD.cracks.length]);
      for (const c of WORLD.cracks) for (const d of WORLD.cracks) if (Math.hypot(426 - c.x - d.x, c.y - d.y) < 30) bad.push([n, 'mirror-on-crack']);
      Z = makeZone('bosque'); S.hero.x = 32; S.hero.y = 344;
      for (const [k, x, y] of [['claro', 25 * 16 + 8, 8], ['mina', 60 * 16, 11 * 16 + 2], ['grove', 7 * 16, 40 * 16 + 10], ['camp', 41 * 16, 37 * 16], ['nico', 34 * 16 + 4, 23 * 16 + 12]]) { const m = qa.path(x, y).miss; if (m > 6) bad.push([n, k, Math.round(m)]); }
    }
    return { N, bad: bad.slice(0, 20), nbad: bad.length };
  });
  console.log(JSON.stringify(r), errs.slice(0, 3));
  await b.close();
})();
