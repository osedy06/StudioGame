// PROTOTYPE - NOT FOR PRODUCTION
// Opens the single file and takes pictures of chosen moments.
const { chromium } = require('playwright'), path = require('path');
(async () => {
  const out = process.argv[2], only = process.argv[3]; const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1920, height: 1080 } });
  p.on('pageerror', e => console.log('ERR', e.message, (e.stack || '').split('\n')[1])); p.on('console', m => console.log('LOG', m.text()));
  await p.goto('file://' + path.resolve(__dirname, '../sala-de-lado.html')); await p.waitForFunction('window.READY', null, { timeout: 20000 });
  await p.evaluate(() => { window.HOLD = true; rnd = seeded(4); window.K = {}; IN.bot = () => ({ ...K }); window.go = (n, k = {}) => { K = k; for (let i = 0; i < n; i++) tick(); K = {}; }; window.at = (x, y) => { G.hero.spawn(x, y); camera(1, true); }; });
  const S = {
    title: 'go(60)', start: 'G.scene="play";go(60);go(70,{right:1})', jump: 'go(20,{right:1});go(38,{right:1,jump:1})', pit: 'at(720,384);go(30);go(24,{right:1,jump:1})', bat: 'at(960,400);go(70);go(9,{hit:1,up:1})',
    wake: 'G.check=1;at(1440,460);go(110)', arena: 'go(170)', run1: 'at(200,460);go(47,{right:1})', run2: 'go(6,{right:1})', run3: 'go(6,{right:1})', fall: 'at(330,300);go(30,{right:1})', pogo: 'at(1500,360);G.bones.x=1520;G.bones.stance();G.bones.think=9;G.hero.ground=false;go(4,{down:1});go(14,{hit:1,down:1})', guard: 'G.hero.hp=5;go(100);G.bones.x=1600;at(1520,460);G.bones.stance();G.bones.think=9;go(40)', block: 'go(9,{hit:1})',
    slashW: 'G.bones.x=1600;at(1510,460);G.bones.attack("slash");go(52)', slash: 'go(16)', dash: 'at(1400,460);G.hero.inv=0;go(12,{right:1,dash:1})',
    thrust: 'G.bones.x=1640;at(1500,460);G.bones.attack("thrust");go(58)', smash: 'G.bones.x=1700;at(1500,460);G.bones.attack("smash");go(95)', stun: 'at(1500,460);G.bones.x=1580;G.bones.go("stun","stun");go(40);go(9,{hit:1})',
    phase2: 'G.bones.breakShield();FX.stop=0;go(50)', hold: 'at(1530,460);G.bones.x=1640;G.bones.stance();G.bones.think=9;go(60)', die: 'G.bones.die();FX.stop=0;go(120)', relic: 'at(2100,460);go(40)', chest: 'at(170,245);go(50)' };
  for (const k in S) { await p.evaluate(S[k] + ';draw()'); if (!only || only.split(',').includes(k)) await p.screenshot({ path: `${out}/${k}.jpg`, type: 'jpeg', quality: 88 }); }
  await b.close();
})();
