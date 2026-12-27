// Escenario: junta render, ciudad y reparto; aplica un estado {h, r, cámara...} al fotograma.
import { T, V, Geo, TR, clamp } from './core.js';
import { Render } from './render.js';
import { Rig, B, solve, pose } from './rig.js';
import { buildHuman, faceCanvas, HD } from './human.js';
import { buildRobot, RD } from './robot.js';
import { buildCity, buildVending, signAtlas } from './city.js';
import { FX } from './fx.js';

export class Stage {
  constructor(canvas, progress = () => {}) { this.R = new Render(canvas); this.canvas = canvas; }
  async load(progress) {
    const R = this.R, wait = () => new Promise(r => setTimeout(r)); const step = async (p, f) => { progress(p); await wait(); f(); };
    await step(.05, () => { const h = buildHuman(); this.H = { rig: h.rig, m: { body: R.add(h.body, { SKIN: 1 }) } }; for (const k in h.hands) this.H.m[k] = R.add(h.hands[k], { SKIN: 1 }); });
    await step(.45, () => { const r = buildRobot(); this.arm = r.arm; this.B = { rig: r.rig, m: { body: R.add(r.body, { SKIN: 1 }) } }; });
    await step(.6, () => {
      this.city = R.add(buildCity().geo, {}, false); const g = new Geo(); g.raw([-1400, 0, -1400, -1400, 0, 1400, 1400, 0, 1400, 1400, 0, -1400], [0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0], [0, 1, 2, 0, 2, 3], { id: 299, kind: 10, line: .5 }); this.ground = R.add(g.build(), {}, false);
      this.vend = [R.add(buildVending(0x2f6fc0)), R.add(buildVending(0xd8323a))];
    });
    await step(.75, () => { this.face = faceCanvas(); const t = this.faceT = new T.CanvasTexture(this.face.canvas); t.anisotropy = 4; R.u.uFace.value = t; const s = new T.CanvasTexture(signAtlas()); s.anisotropy = 8; R.u.uSign.value = s; });
    await step(.85, () => { this.fx = new FX(R); });
    // materiales con huesos: cada actor comparte sus uniformes
    for (const a of [this.H, this.B]) { a.bB = [...Array(66)].map(() => new T.Vector4()); a.bP = [...Array(66)].map(() => new T.Vector4()); for (const k in a.m) { const u = a.m[k].userData.a.uniforms; u.uB.value = a.bB; u.uP.value = a.bP; } }
    progress(1);
  }
  // esqueletos en el instante dado
  bones(st, who) { return who === 'h' ? solve(HD, st, st.tie || [[0, -1, .05], [0, -1, .05], [0, -1, .05]]) : solve(RD, st); }
  put(actor, W, Wp, smear, vel) { const { rig } = actor; rig.write(W, rig.cur); rig.write(Wp || W, rig.prev); for (let i = 0; i < 66; i++) { actor.bB[i].fromArray(rig.cur, i * 4); actor.bP[i].fromArray(rig.prev, i * 4); } for (const k in actor.m) { const u = actor.m[k].userData.a.uniforms; u.uSmear.value = smear || 0; u.uSmF.value = actor === this.B ? 4 : 13; u.uVel.value.copy(vel || V()); } }
}
