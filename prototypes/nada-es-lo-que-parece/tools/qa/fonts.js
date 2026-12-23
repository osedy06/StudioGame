// PROTOTYPE - NOT FOR PRODUCTION (automated play-test)
const { chromium } = require('playwright');
const fs = require('fs');
const DIST = 'file:///home/user/StudioGame/prototypes/nada-es-lo-que-parece/dist/nada-es-lo-que-parece.html';
(async () => {
  const b = await chromium.launch();
  for (const [w, h, d] of [[852, 480, 1], [1366, 657, 1.25], [1536, 730, 1.25], [700, 420, 1], [1280, 720, 1.5]]) {
    const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: d }); const p = await ctx.newPage();
    const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.goto(DIST + '?manual=1'); await p.evaluate(() => localStorage.clear()); await p.goto(DIST + '?manual=1');
    await p.waitForFunction(() => window.game && game.scene === 'title');
    await p.addScriptTag({ content: fs.readFileSync('/tmp/qa/harness.js', 'utf8') });
    await p.evaluate(() => game.step(20)); await p.screenshot({ path: `/tmp/qa/F_${w}_title.png` });
    await p.evaluate(() => { game.tap('Enter'); game.step(1); game.type('Edu'); game.tap('Enter'); game.step(2); game.tap('Enter'); game.step(2); }); await p.screenshot({ path: `/tmp/qa/F_${w}_help.png` });
    await p.evaluate(() => { game.tap('Escape'); game.step(30); const n = game.Z.npcs.find(n => n.id === 'marta'); qa.walk(n.x + 14, n.y + 2, 800, 8); game.tap('KeyE'); game.step(30); }); await p.screenshot({ path: `/tmp/qa/F_${w}_talk.png` });
    await p.evaluate(() => { qa.closeTalk(); game.tap('KeyQ'); game.step(2); }); await p.screenshot({ path: `/tmp/qa/F_${w}_notes.png` });
    await p.evaluate(() => { game.tap('KeyQ'); game.step(1); game.tap('KeyM'); game.step(2); }); await p.screenshot({ path: `/tmp/qa/F_${w}_map.png` });
    await p.evaluate(() => { game.tap('KeyM'); game.step(1); game.tap('KeyC'); game.step(2); }); await p.screenshot({ path: `/tmp/qa/F_${w}_growth.png` });
    console.log(w, h, d, await p.evaluate(() => [canvas.width, canvas.height, canvas.style.width]), errs);
    await ctx.close();
  }
  await b.close();
})();
