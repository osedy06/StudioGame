// PROTOTYPE - NOT FOR PRODUCTION (visual check)
const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const b = await chromium.launch();
  const ctx = await b.newContext({ viewport: { width: 1146, height: 646 } }); const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('file:///home/user/StudioGame/prototypes/nada-es-lo-que-parece/dist/nada-es-lo-que-parece.html?manual=1&autostart=1&name=Edu'); await p.waitForFunction(() => window.game && game.scene === 'play');
  await p.addScriptTag({ content: fs.readFileSync('/tmp/qa/harness.js', 'utf8') });
  const sh = n => p.screenshot({ path: `/tmp/qa/V_${n}.png` });
  await p.evaluate(() => { game.S.panel = null; game.P.time = 0.3; game.step(120); }); await sh('plaza_dia');
  await p.evaluate(() => { game.P.time = 0.55; game.step(60); }); await sh('plaza_atardecer');
  await p.evaluate(() => { game.P.time = 0.8; game.step(60); }); await sh('plaza_noche');
  await p.evaluate(() => { game.P.time = 0.3; game.P.hp = 99; game.go('bosque', 34 * 16, 22 * 16); game.step(90); }); await sh('bosque_dia');
  await p.evaluate(() => { game.P.time = 0.6; game.go('bosque', 41 * 16, 37 * 16); game.step(90); }); await sh('bosque_campamento');
  await p.evaluate(() => { game.P.time = 0.5; game.go('claro', 213, 214); game.step(90); }); await sh('claro');
  await p.evaluate(() => { game.go('mina', 27 * 16, 12 * 16); game.step(90); }); await sh('mina');
  await p.evaluate(() => { game.go('espejo', 120, 212); game.step(90); }); await sh('espejo');
  await p.evaluate(() => { game.go('cripta', 213, 200); game.step(90); }); await sh('cripta');
  await p.evaluate(() => { game.go('plaza', 22 * 16, 20 * 16); game.P.time = 0.3; game.step(30); game.tap('Space'); game.step(7); }); await sh('tajo');
  console.log(errs); await b.close();
})();
