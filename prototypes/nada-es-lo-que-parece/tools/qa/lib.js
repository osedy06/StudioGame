// PROTOTYPE - NOT FOR PRODUCTION (automated play-test, run with node from /tmp/qa)
const { chromium } = require('playwright');
const fs = require('fs');
const URL = 'file:///home/user/StudioGame/prototypes/nada-es-lo-que-parece/index.html';
async function open(query = '?manual=1&autostart=1&name=Edu&motive=1', clear = true) {
  const b = await chromium.launch(); const ctx = await b.newContext({ viewport: { width: 852, height: 480 } }); const p = await ctx.newPage();
  const errs = []; p.on('pageerror', e => errs.push(e.message + ' ' + (e.stack || '').split('\n')[1])); p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); });
  if (clear) { await p.goto(URL + '?manual=1'); await p.evaluate(() => localStorage.clear()); }
  await p.goto(URL + query); await p.waitForFunction(() => window.game && game.scene !== 'boot');
  await p.addScriptTag({ content: fs.readFileSync('/tmp/qa/harness.js', 'utf8') });
  return { b, p, errs, shot: (n) => p.screenshot({ path: '/tmp/qa/' + n + '.png' }) };
}
module.exports = { open, URL };
