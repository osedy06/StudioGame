// PROTOTYPE - NOT FOR PRODUCTION (automated play-test, run with node from /tmp/qa)
window.qa = (() => {
  const G = window.game;
  const dirs = ['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown'];
  function release() { for (const d of dirs) G.hold(d, false); }
  function avoid(x, y) {
    const Z = G.Z;
    for (const o of Z.holes) if (Math.hypot(o.x - x, o.y - y) < o.r + 6) return true;
    if (Z.boss && Z.boss.cracks) for (const c of Z.boss.cracks) if (Math.hypot(c.x - x, (c.y - y) * 1.3) < 15) return true;
    return false;
  }
  function path(tx, ty) {
    const Z = G.Z, C = 4, w = Math.ceil(Z.w / C), h = Math.ceil(Z.h / C), S = G.S;
    const sx = Math.round(S.hero.x / C), sy = Math.round(S.hero.y / C);
    const ok = (cx, cy) => cx >= 0 && cy >= 0 && cx < w && cy < h && !blocked(cx * C, cy * C) && !avoid(cx * C, cy * C);
    let best = null, bd = 1e9; const prev = new Int32Array(w * h).fill(-1), q = [sy * w + sx]; prev[sy * w + sx] = sy * w + sx;
    for (let qi = 0; qi < q.length; qi++) {
      const i = q[qi], cx = i % w, cy = (i / w) | 0, d = Math.hypot(cx * C - tx, cy * C - ty);
      if (d < bd) { bd = d; best = i; } if (d < 3) break;
      for (const [ax, ay] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const nx = cx + ax, ny = cy + ay, j = ny * w + nx; if (nx < 0 || ny < 0 || nx >= w || ny >= h || prev[j] >= 0) continue; if (!ok(nx, ny)) continue; prev[j] = i; q.push(j); }
    }
    const out = []; let i = best; while (i !== prev[i]) { out.push([(i % w) * C, ((i / w) | 0) * C]); i = prev[i]; } out.reverse();
    return { pts: out, miss: bd };
  }
  // walk to (tx,ty); returns {ok, dist, steps}
  function walk(tx, ty, maxSteps = 3000, near = 6) {
    let p = path(tx, ty), k = 0, steps = 0, stuck = 0, last = null; const zone = G.Z.id;
    while (steps < maxSteps) {
      const S = G.S; if (!S || G.Z.id !== zone || S.fallen) break;
      const h = S.hero; if (Math.hypot(h.x - tx, h.y - ty) < near) break;
      if (S.freeze > 0) { G.step(1); continue; }   // hit-stop: frozen time
      if (S.talk) { G.tap('Enter'); G.step(1); steps++; continue; }
      if (steps % 40 === 0) { p = path(tx, ty); k = 0; }
      while (k < p.pts.length - 1 && Math.hypot(p.pts[k][0] - h.x, p.pts[k][1] - h.y) < 3) k++;
      const wp = p.pts[Math.min(k + 1, p.pts.length - 1)] || [tx, ty];
      const dx = wp[0] - h.x, dy = wp[1] - h.y; release();
      if (dx < -1) G.hold('ArrowLeft', true); if (dx > 1) G.hold('ArrowRight', true); if (dy < -1) G.hold('ArrowUp', true); if (dy > 1) G.hold('ArrowDown', true);
      G.step(1); steps++;
      if (last && Math.hypot(h.x - last[0], h.y - last[1]) < 0.01) stuck++; else stuck = 0; last = [h.x, h.y];
      if (stuck > 90) break;
    }
    release(); G.step(1);
    const S = G.S, h = S.hero; return { ok: G.Z.id !== zone || Math.hypot(h.x - tx, h.y - ty) < near + 2, zone: G.Z.id, x: Math.round(h.x), y: Math.round(h.y), steps, miss: Math.round(p.miss) };
  }
  function closeTalk(n = 20) { for (let i = 0; i < n && (G.S.talk || G.S.menu); i++) { if (G.S.menu) { G.tap('Escape'); } else G.tap('Enter'); G.step(12); } }
  function talkLog(n = 20) { const out = []; for (let i = 0; i < n && G.S.talk; i++) { const t = G.S.talk; out.push(t.pages[t.i].lines.join(' ')); G.tap('Enter'); G.step(12); } return out; }
  return { path, walk, release, closeTalk, talkLog };
})();
