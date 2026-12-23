// PROTOTYPE - NOT FOR PRODUCTION
// Bridge to pixelfx (vendor/pixelfx.js, MIT License: Patch, Hugo Duprez; see the credits in the pause menu).
// Each effect draws into its own small frame of art pixels. Its colour goes in with the scene and its light is
// added after the dark, so fires, hits and runes really glow. One-shot effects (hits, poofs, feathers) live
// in FXL.live; looping ones (torches, campfires, braziers, runes) are kept per zone by a key.
'use strict';
const FXL = { live: [], loops: new Map(), zone: null, seed: 1, frame: 0 };

/** A live effect at world (x, y). o: pixelfx options plus px (art pixels per effect pixel), layer, glow. */
function fxMake(name, x, y, o) {
  if (!window.PFX || !PFX.FX[name]) return null;
  const M = PFX.FX[name], [w, h] = M.meta.size, [ox, oy] = M.meta.origin || [w / 2, h * 0.75];
  const opt = Object.assign({ seed: FXL.seed++ }, o || {}), ang = opt.angle || 0, fl = !!opt.flip;
  let fw = w, fh = h, x0 = fl ? -(w - ox) : -ox, y0 = -oy;
  if (ang) { const R = Math.ceil(Math.hypot(Math.max(ox, w - ox), Math.max(oy, h - oy))); fw = fh = 2 * R; x0 = y0 = -R; }
  const frame = PFX.createFrame(fw, fh, x0, y0), fx = PFX.createFx(M, Object.assign({}, opt, { x: 0, y: 0 }));
  const mk = () => { const c = document.createElement('canvas'); c.width = fw; c.height = fh; return c; };
  return { name, fx, frame, x, y, x0, y0, fw, fh, px: opt.px || 1, cv: mk(), lv: mk(), ic: new ImageData(fw, fh), il: new ImageData(fw, fh),
    lightOnly: { w: fw, h: fh, color: new Uint32Array(fw * fh), light: frame.light }, at: -1, seen: 0, alpha: 1, glow: opt.glow === undefined ? 1 : opt.glow };
}
/** Starts a one-shot effect. */
function fxSpawn(name, x, y, o) { const e = fxMake(name, x, y, o); if (e) FXL.live.push(e); return e; }
/** A looping effect kept under key in this zone; made the first time it is asked for. */
function fxLoop(key, name, x, y, o) {
  let e = FXL.loops.get(key);
  if (!e) { e = fxMake(name, x, y, o); if (!e) return null; FXL.loops.set(key, e); }
  e.seen = FXL.frame; return e;
}
function fxUpdate(dt) {
  if (FXL.zone !== Z) { FXL.zone = Z; FXL.live = []; FXL.loops.clear(); }
  for (const e of FXL.live) e.fx.update(dt);
  FXL.live = FXL.live.filter(e => !e.fx.done());
  for (const e of FXL.loops.values()) if (FXL.frame - e.seen < 30) e.fx.update(dt);
}
// pixelfx animates at 30 fps: a frame is composited again only when the effect moved on
function fxRender(e) {
  const k = Math.floor(e.fx.t * 30); if (k === e.at) return; e.at = k;
  PFX.clearFrame(e.frame); e.fx.draw(e.frame);
  PFX.composite(e.frame, e.ic.data, null, 0); e.cv.getContext('2d').putImageData(e.ic, 0, 0);
  PFX.composite(e.lightOnly, e.il.data, null, 1); e.lv.getContext('2d').putImageData(e.il, 0, 0);
}
function fxBox(e) { const s = e.px / ART; return [snap(e.x + e.x0 * s), snap(e.y + e.y0 * s), e.fw * s, e.fh * s]; }
/** Draws an effect's colour (in world units, inside drawWorld). */
function fxDraw(e) {
  if (!e) return; fxRender(e); const [x, y, w, h] = fxBox(e);
  ctx.globalAlpha = e.alpha; ctx.drawImage(e.cv, x, y, w, h); ctx.globalAlpha = 1;
}
/** Adds an effect's light (after the dark). */
function fxLight(e) {
  if (!e || e.glow <= 0) return; fxRender(e); const [x, y, w, h] = fxBox(e);
  ctx.save(); ctx.globalCompositeOperation = 'lighter'; ctx.globalAlpha = e.glow * e.alpha; ctx.drawImage(e.lv, x, y, w, h); ctx.restore();
}
/** One-shots draw over the scene; every effect's light is added after the dark. */
function fxDrawLive() { for (const e of FXL.live) fxDraw(e); }
function fxDrawLights() { FXL.frame++; for (const e of FXL.live) fxLight(e); for (const e of FXL.loops.values()) if (FXL.frame - e.seen < 2) fxLight(e); }

// ---- What the game asks for ----------------------------------------------------------------------------------
const DIR_ANGLE = [Math.PI / 2, 0, 0, -Math.PI / 2];   // down, left (mirrored), right, up
/** The sword's arc, turned to where the hero faces and sized to the sword's real reach. */
function fxSlash(h, reach) {
  const [dx, dy] = DIRV[h.dir], ang = DIR_ANGLE[h.dir], flip = h.dir === 1, R = Math.round(reach * ART * 0.85);
  const cx = h.x + dx * reach * 0.35, cy = h.y - 11 + dy * reach * 0.35;
  const lx = (flip ? -6 : 6) / ART, ly = -26 / ART, c = Math.cos(ang), s = Math.sin(ang);
  fxSpawn('slash', cx - (lx * c - ly * s), cy - (lx * s + ly * c), { angle: ang, flip, radius: R, layer: 'over' });
}
/** A hit: sparks along the blow, and the world holds still for a moment. */
function fxHit(x, y, fromX, fromY, big) {
  const dx = x - fromX, dy = y - fromY, vertical = Math.abs(dy) > Math.abs(dx);
  fxSpawn(big ? 'crit' : 'hitspark', x, y, { px: big ? 1 : 2, flip: !vertical && dx < 0, angle: vertical ? (dy > 0 ? Math.PI / 2 : -Math.PI / 2) : 0 });
  S.freeze = Math.max(S.freeze || 0, tune.hitStop * (big ? 1.8 : 1));
}
