// PROTOTYPE - NOT FOR PRODUCTION (automated play-test)
// A clumsy human: reacts late, misses some dodges, swings at the wrong moment.
// style 'learned' (default): has watched the creatures, so mostly waits for their opening and
// doesn't repeat the same blow without a pause; still impatient now and then.
// style 'masher': walks up and hammers the attack button, never dodges.
window.human = (() => {
  const G = window.game; let R = makeRng(4242);
  const dirs = ['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown'];
  let seen = new Map(); // threat id -> time first seen
  const P = { react: [0.22, 0.5], missDodge: 0.3, whiff: 0.2, swingGap: 0.38, impatience: 0.2, style: 'learned' };
  function setMove(dx, dy) { for (const d of dirs) G.hold(d, false); if (dx < -0.3) G.hold('ArrowLeft', true); if (dx > 0.3) G.hold('ArrowRight', true); if (dy < -0.3) G.hold('ArrowUp', true); if (dy > 0.3) G.hold('ArrowDown', true); }
  // threats: [{id, x, y}] — sources of danger that a person could see coming
  function threats() {
    const out = [], h = G.S.hero, Z = G.Z;
    for (const e of Z.enemies) {
      if (e.gone) continue;
      if (e.kind === 'skeleton' && (e.state === 'wind' || e.state === 'bash')) out.push({ ref: e, x: e.x, y: e.y });
      if (e.kind === 'wolf' && e.state === 'roar' && e.t > 0) out.push({ id: e.t0 = e.t0 && e.state === 'roar' ? e.t0 : {}, x: e.x, y: e.y, side: true });
      if (e.kind === 'bunny' && e.slam && e.slam.t < 0) out.push({ id: e.slam, x: e.slam.x, y: e.slam.y });
      if (e.kind === 'bat' && e.state === 'aim') out.push({ id: e.aimId = e.aimId && e.state === 'aim' ? e.aimId : {}, x: e.x, y: e.y, side: true });
      if (e.kind === 'stump' && e.state === 'spinwarn') out.push({ id: e.spinId = e.spinId && e.state === 'spinwarn' ? e.spinId : {}, x: e.x, y: e.y });
    }
    for (const e of Z.enemies) { if (e.state !== 'aim') e.aimId = null; if (e.state !== 'spinwarn') e.spinId = null; }
    const b = Z.boss;
    if (b && b.name === 'queen') { for (const hz of b.hazards) if (hz.t < 0) { const near = hz.type === 'hands' ? Math.hypot(h.x - hz.x, h.y - hz.y) < 26 : hz.vertical ? Math.abs(h.x - hz.at) < 20 : Math.abs(h.y - hz.at) < 20; if (near) out.push({ id: hz, x: hz.x || (hz.vertical ? hz.at : h.x), y: hz.y || (hz.vertical ? h.y : hz.at), line: hz.type === 'wail' ? (hz.vertical ? 'v' : 'h') : null }); } if (b.q.state === 'windup') out.push({ id: b.q.target, x: b.q.x, y: b.q.y }); }
    if (b && b.name === 'beast' && b.state === 'tell' && b.target && !b.target.bell) out.push({ id: b.target, x: b.x, y: b.y });
    if (b && b.name === 'knight' && b.state === 'wind') out.push({ id: b.v || b, x: b.x, y: b.y });
    return out;
  }
  // a skeleton's wind-up gets a fresh id each time it starts
  const windIds = new WeakMap();
  function tid(th) { if (!th.ref) return th.id; let m = windIds.get(th.ref); if (!m || m.state !== th.ref.state || m.t > th.ref.t) { m = { state: th.ref.state, t: th.ref.t, id: {} }; windIds.set(th.ref, m); } m.t = th.ref.t; return m.id; }
  let lastSwing = 0, t = 0, lastDir = -1, sameRun = 0, stuck = 0, lastD = 1e9;
  /** One step of play. target: {x,y} to approach (or null), foe: something to hit (or null). */
  function step(target, foe) {
    const h = G.S.hero;
    if (G.S.freeze > 0) { G.step(1); return; }   // a hit-stop is frozen time for a person too
    t += 1 / 60;
    if (G.S.talk) { G.tap('Enter'); G.step(1); return; }
    const masher = P.style === 'masher';
    let dodged = false;
    if (!masher) for (const th of threats()) {
      const id = tid(th);
      if (!seen.has(id)) seen.set(id, { t, react: P.react[0] + R() * (P.react[1] - P.react[0]), miss: R() < P.missDodge });
      const s = seen.get(id);
      if (!s.done && t - s.t > s.react) { s.done = true; if (!s.miss) { let dx = h.x - th.x, dy = h.y - th.y; if (th.line === 'v') { dx = h.x < th.x ? -1 : 1; dy = 0; } if (th.line === 'h') { dy = h.y < th.y ? -1 : 1; dx = 0; } if (th.side) { const ox = dx; dx = -dy; dy = ox; } const l = Math.hypot(dx, dy) || 1; setMove(dx / l, dy / l); G.tap('ShiftLeft'); G.step(1); dodged = true; } }
    }
    if (dodged) return;
    let mx = 0, my = 0;
    if (foe) {
      const dx = foe.x - h.x, dy = foe.y - h.y, d = Math.hypot(dx, dy);
      const isCreature = !!foe.kind, open = masher || !isCreature || typeof foeOpen !== 'function' || foeOpen(foe);
      if (!open && !foe.impatient && d < 40) {
        // wait just out of reach, sidestepping, for the opening
        if (d < 30) { mx = -dx / d; my = -dy / d; } else { mx = -dy / d * 0.7; my = dx / d * 0.7; }
        if (R() < 0.004) foe.impatient = 0.6;   // now and then a person swings anyway
      } else if (d > 20) {
        // something in the way (a tree, a wall): a person walks around it
        stuck = d >= lastD - 0.05 ? stuck + 1 : 0; lastD = d;
        if (stuck > 45 && window.qa && qa.path) { const pts = qa.path(foe.x, foe.y).pts || []; const wp = pts[Math.min(2, pts.length - 1)]; if (wp) { const wx = wp[0] - h.x, wy = wp[1] - h.y, wl = Math.hypot(wx, wy) || 1; mx = wx / wl; my = wy / wl; } else { mx = dx / d; my = dy / d; } if (stuck > 120) stuck = 0; }
        else { mx = dx / d; my = dy / d; }
      }
      else {
        const dir = R() < P.whiff && !masher ? Math.floor(R() * 4) : (Math.abs(dx) > Math.abs(dy) ? (dx < 0 ? 1 : 2) : (dy < 0 ? 3 : 0));
        const gap = masher ? 0 : P.swingGap, tooSame = !masher && dir === lastDir && sameRun >= 1 && t - lastSwing < 0.65;
        if (t - lastSwing > gap && !tooSame) { lastSwing = t; sameRun = dir === lastDir ? sameRun + 1 : 1; lastDir = dir; h.dir = dir; G.tap('Space'); }
        else if (!masher) { mx = (R() - 0.5) * 0.8; my = (R() - 0.5) * 0.8; }
      }
      if (foe.impatient) { foe.impatient -= 1 / 60; if (foe.impatient <= 0) foe.impatient = 0; }
    } else if (target) { const dx = target.x - h.x, dy = target.y - h.y, d = Math.hypot(dx, dy); if (d > 4) { mx = dx / d; my = dy / d; } }
    setMove(mx, my); G.step(1);
  }
  function release() { for (const d of dirs) G.hold(d, false); }
  return { step, release, P, reset() { seen = new Map(); t = 0; lastSwing = -1; lastDir = -1; sameRun = 0; } };
})();
