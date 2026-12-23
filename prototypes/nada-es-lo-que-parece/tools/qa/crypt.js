// PROTOTYPE - NOT FOR PRODUCTION (visual check)
const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const b = await chromium.launch();
  for (const [name, url] of [['antes', 'file:///tmp/qa/antes.html'], ['despues', 'file:///home/user/StudioGame/prototypes/nada-es-lo-que-parece/dist/nada-es-lo-que-parece.html']]) {
    const ctx = await b.newContext({ viewport: { width: 1146, height: 646 } }); const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.goto(url + '?manual=1&autostart=1&name=Edu'); await p.waitForFunction(() => window.game && game.scene === 'play');
    await p.addScriptTag({ content: fs.readFileSync('/tmp/qa/harness.js', 'utf8') });
    await p.evaluate(() => { game.S.panel = null; game.go('cripta', 213, 210); game.step(150); qa.walk(213, 200, 100, 4); game.S.hero.dir = 3; game.tap('Space'); game.step(4); });
    await p.screenshot({ path: `/tmp/qa/cripta-${name}.png` });
    await p.evaluate(() => { game.P.time = 0.8; game.go('plaza', 22 * 16, 19 * 16); game.step(60); });
    await p.screenshot({ path: `/tmp/qa/plaza-${name}.png` });
    await p.evaluate(() => { game.go('mina', 6 * 16, 18 * 16); game.step(60); });
    await p.screenshot({ path: `/tmp/qa/mina-${name}.png` });
    console.log(name, errs);
  }
  await b.close();
})();
