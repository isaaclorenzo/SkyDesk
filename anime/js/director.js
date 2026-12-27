// Director: para cualquier instante t compone el fotograma completo (permite saltar y renderizar en paralelo).
import { T, V, clamp, lerp, n1, ss, E, hash } from './core.js';
import { SHOTS, EV, HIT, DUR, TC, at } from './shots.js';
import { solve, B } from './rig.js'; import { HD } from './human.js'; import { RD } from './robot.js';
import { Ink2D } from './fx.js';
const DAY = { shade: [.5, .43, .74], lit: [1.03, .98, .93] };
export class Director {
  constructor(stage) { this.s = stage; this.I = new Ink2D(stage.R.g, stage.R.cam); this.tail = V(); 
    const R = stage.R; this.arms = [...Array(9)].map(() => { const m = R.add(stage.arm, {}, false); m.visible = false; return m; }); }
  find(t) { let s = SHOTS[0]; for (const q of SHOTS) if (t >= q.a - 1e-4) s = q; return s; }
  chest(st) { return at(HD, st, B.chest); }
  // calm: sin destellos ni sacudidas fuertes
  frame(t, calm = false) {
    t = clamp(Math.round(t * 24) / 24, 0, DUR - 1 / 24); const { s, I } = this, R = s.R, u = R.u, p = R.p, sh = this.find(t), l = Math.max(0, t - sh.a), st = (sh.step ?? 2) / 24, f0 = Math.ceil(sh.a * 24 - 1e-3) / 24, tq = f0 + Math.floor((t - f0) / st + 1e-3) * st, q = Math.max(0, tq - sh.a);
    const c = sh.cast(q, tq), pv = q > 0 ? sh.cast(Math.max(0, q - st), Math.max(sh.a, tq - st)) : c, P = sh.post ? sh.post(l, t) : {};
    u.uT.value = tq;
    // cámara
    const cam = sh.cam(l, t), cp = V(...cam.p), ct = V(...cam.t); let k = 0; for (const h of HIT) { const d = t - h.t; if (d >= 0 && d < 1.2) k += h.a * Math.exp(-5.5 * d); } if (calm) k *= .25;
    const dist = Math.min(cp.distanceTo(ct), 14), a = (k * .035 + (cam.sh || 0) * .006) * dist * Math.tan(cam.f * Math.PI / 360) * 1.6; const f = t * 24; ct.add(V(n1(f * .9, 1), n1(f * .9, 2), n1(f * .9, 3)).multiplyScalar(a)); cp.add(V(n1(f * .7, 4), n1(f * .7, 5), n1(f * .7, 6)).multiplyScalar(a * .4));
    R.cam.position.copy(cp); R.cam.fov = cam.f; const fw = ct.clone().sub(cp).normalize(), rt = V().crossVectors(fw, V(0, 1, 0)).normalize(), up = V().crossVectors(rt, fw); R.cam.up.copy(up.multiplyScalar(Math.cos(cam.roll || 0)).addScaledVector(rt, Math.sin((cam.roll || 0) + k * .006 * n1(f, 9)))); R.cam.lookAt(ct); R.cam.updateMatrixWorld(); R.cam.updateProjectionMatrix();
    // luz y color
    u.uL.value.set(...(sh.L || [.5, .7, -.3])).normalize(); u.uSunR.value = sh.sunR || 0; u.uSun.value.set(...(sh.sun || [0, .13, 1])).normalize(); u.uRim.value.set(0, .25, 1).normalize(); const kS = P.shadeK ?? 1; u.uShade.value.set(...DAY.shade).multiplyScalar(kS); u.uLit.value.set(...DAY.lit).multiplyScalar(.5 + .5 * kS); u.uHole.value = P.hole || 0; u.uSilh.value = P.silh || 0; u.uDrift.value = t * .00025; let fl = 0; for (const h of HIT) { const d = t - h.t; if (d >= 0 && d < .3 && h.imp.length) fl = Math.max(fl, 1 - d / .3); } u.uFlashL.value = fl * .5;
    const w = c.pow || [1, 0, 0]; u.uPow.value.set(w[0], w[1], w[2], 0);
    // reparto
    const show = (A, v) => { for (const k in A.m) A.m[k].visible = v; }; show(s.H, !!c.h); show(s.B, !!c.r && !c.pov); let center = ct;
    if (c.h) {
      const W0 = s.bones(pv.h || c.h, 'h'), pos = i => { const x = Math.max(0, q - i / 12); return this.chest((sh.cast(x, sh.a + x).h) || c.h); }; const c0 = pos(0), v1 = q > 1 / 12 ? c0.clone().sub(pos(1)).multiplyScalar(12) : V(); if (v1.length() > 14) v1.setLength(14);
      const tie = [0, 1, 2].map(i => [.28 * n1(tq * 2.2 - i * .6, 1) + .16 * i - v1.x * .16 * (i + 1) * .6, -1 + .12 * i - v1.y * .14 * (i + 1) * .6, .22 * Math.sin(tq * 5 - i * 1.1) + .08 - v1.z * .16 * (i + 1) * .6]);
      const W = s.bones({ ...c.h, tie }, 'h'); if (c.faceK) { W[4].multiply(new T.Matrix4().makeScale(.84, 1.05, 1.06)); W[4].multiply(new T.Matrix4().set(1, -.22, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)); }
      s.put(s.H, W, s.bones({ ...(pv.h || c.h), tie }, 'h'), c.smear ? c.smear * .7 : 0, v1.clone().add(V(1.2, .2, -.4)));
      const o = !!c.h.open; for (const k of ['L', 'R']) { s.H.m['fist' + k].visible = !o; s.H.m['open' + k].visible = o; }
      if (s.face.draw(c.h.e || {})) s.faceT.needsUpdate = true; center = V().setFromMatrixPosition(W[2]);
    }
    if (c.r) { const W = s.bones(c.r, 'r'); s.put(s.B, W, s.bones(pv.r || c.r, 'r'), (c.smear || 0) * .8); const rc = V().setFromMatrixPosition(W[2]); center = c.h ? center.clone().lerp(rc, rc.distanceTo(center) < 14 ? .5 : 0) : rc; }
    // imágenes residuales de los puños
    this.arms.forEach((m, i) => { m.visible = i < (c.arms || 0); if (!m.visible) return; const g = Math.floor(t * 12) + i * 17, e = hash(g * 1.3), y = 1.0 + 1.25 * hash(g * 2.1), x = 3 + 1.7 * (hash(g * 3.7) - .5), z = lerp(12.6, 13.35, E.o(e)); m.position.set(x + (x - 3) * .5, y + .35, z - .5); const to = V(3 + (x - 3) * .45, y * .5 + .75, 14.6), d = to.sub(m.position).normalize(); m.quaternion.setFromUnitVectors(V(0, -1, 0), d); m.scale.set(.82, 1.25, .82); const rel = V().copy(R.cam.position).sub(m.position), al = clamp(rel.dot(d), -.3, 1.7); if (rel.addScaledVector(d, -al).length() < .62) m.visible = false; });
    // utilería
    const fall = clamp((t - TC) / .35); s.vend[0].position.set(7.72, .16 + .12 * E.o(fall), 16.5); s.vend[0].rotation.set(0, -Math.PI / 2 - .25 * fall, -.02 - .28 * E.b(fall) * (fall > 0), 'YXZ'); s.vend[1].position.set(7.72 - 1.1 * fall, .16 + .3 * E.i(fall), 17.7 + .3 * fall); s.vend[1].rotation.set(1.52 * E.i(fall), -Math.PI / 2 + .3 * fall, 0, 'YXZ');
    s.vend.forEach(v => { v.visible = !(P.bg > .5); }); s.city.visible = s.ground.visible = true;
    // efectos
    const F = s.fx; F.begin(); F.events(EV, t); if (sh.glow) sh.glow(F, t, c); F.end();
    // montaje
    p.uSeed.value = (P.seed || 0) % 977 + .5; p.uBg.value = P.bg || 0; p.uBgR.value = P.bgR ?? -1; if (P.bgA) p.uBgA.value.set(...P.bgA); if (P.bgB) p.uBgB.value.set(...P.bgB); const fo = P.focus ? P.focus.clone().project(R.cam) : V(); p.uFocus.value.set(clamp(fo.x * .5 + .5, -.5, 1.5), clamp(fo.y * .5 + .5, -.5, 1.5)); if (P.bgR < 0 && P.bgR !== -1) p.uBgR.value = P.bgR + Math.PI;
    p.uZoom.value = P.zoom || 0; p.uSat.value = P.sat ?? 1; p.uBars.value = P.bars ?? 0; p.uFade.value.set(...(P.fade || [0, 0, 0, 0])); p.uCA.value = Math.min(.012, k * .0035);
    let imp = 0; for (const h of HIT) { const i = Math.round((t - h.t) * 24); if (i >= 0 && i < h.imp.length) { imp = h.imp[i]; if (h.c) p.uImpC.value.set(...h.c); } } p.uImp.value = calm ? 0 : imp; if (calm) { u.uFlashL.value = 0; if (P.fade && P.fade[0] > .5) p.uFade.value.w *= .3; p.uSeed.value = Math.floor(t * 3) + .5; }
    I.clear(); I.cam = R.cam; if (sh.ov) sh.ov(l, t, I, c);
    R.render(center, I.used);
  }
}
