// PROTOTYPE - NOT FOR PRODUCTION (automated play-test)
const { open } = require('./lib');
(async () => {
  const { b, p, errs, shot } = await open('?manual=1');
  const E = (f, a) => p.evaluate(f, a);
  await E(() => game.step(60)); await shot('L01_title');
  await E(() => { game.tap('Enter'); game.step(1); game.type('Edu'); game.tap('Enter'); game.step(2); game.tap('Enter'); game.step(2); game.tap('Escape'); game.step(30); game.P.points = 1; game.step(5); }); await shot('L02_plaza');
  await E(() => { game.P.hp = 99; game.go('bosque', 32, 344); qa.walk(12 * 16, 25 * 16, 3000, 6); game.step(10); }); await shot('L03_forest');
  await E(() => { qa.walk(40 * 16, 21 * 16, 3000, 6); qa.walk(40 * 16, 34 * 16, 3000, 6); game.tap('KeyM'); game.step(2); }); await shot('L04_map_forest');
  await E(() => { game.tap('KeyM'); game.step(1); game.go('claro', 213, 214); game.step(20); const bl = game.Z.boss.bells[3]; qa.walk(bl.x - 4, bl.y + 14, 300, 4); game.step(5); }); await shot('L05_claro');
  await E(() => { game.tap('KeyM'); game.step(2); }); await shot('L06_map_claro');
  await E(() => { game.tap('KeyM'); game.step(1); game.go('mina', 26 * 16 + 8, 17 * 16); qa.walk(30 * 16, 14 * 16, 400, 6); game.step(10); }); await shot('L07_mine');
  await E(() => { game.go('mina', 6 * 16, 18 * 16); game.step(20); }); await shot('L08_mine_start');
  await E(() => { game.go('espejo', 120, 212); game.step(30); }); await shot('L09_espejo');
  await E(() => { game.go('plaza', 22 * 16, 19 * 16); game.tap('KeyM'); game.step(2); }); await shot('L10_map_plaza');
  console.log(errs);
  await b.close();
})();
