// Banda sonora y efectos: todo se sintetiza aquí, sin ninguna muestra grabada.
import { clamp, hash, rng, TAU } from './core.js';
import { SND, DUR } from './shots.js';
export async function score(sr = 44100, progress = () => {}) {
  const ac = new OfflineAudioContext(2, Math.ceil(DUR * sr), sr), { sin, exp, random, pow, PI, max, min, tanh } = Math; let sd = 7; const rnd = () => (sd = (sd * 16807) % 2147483647) / 2147483647 * 2 - 1;
  const cache = {}, make = (key, d, f) => { if (cache[key]) return cache[key]; const b = ac.createBuffer(1, Math.ceil(d * sr), sr), x = b.getChannelData(0); f(x); const n = min(400, x.length); for (let i = 0; i < n; i++) x[x.length - 1 - i] *= i / n; return cache[key] = b; };
  // filtros sencillos dentro del búfer
  const lp = () => { let y = 0; return (x, f) => y += (1 - exp(-TAU * f / sr)) * (x - y); }, bp = () => { let l = 0, b = 0; return (x, f, q = .3) => { const w = 2 * sin(PI * min(f, sr / 6.5) / sr); l += w * b; const h = x - l - q * b; b += w * h; return b; }; };
  const master = ac.createDynamicsCompressor(); master.threshold.value = -13; master.ratio.value = 5; master.attack.value = .003; master.release.value = .16; const out = ac.createGain(); out.gain.value = .8; master.connect(out); out.connect(ac.destination);
  const bus = g => { const n = ac.createGain(); n.gain.value = g; n.connect(master); return n; }, mus = bus(.62), fx = bus(.8), amb = bus(1.1);
  const ir = ac.createBuffer(2, sr * 2.6, sr); for (let c = 0; c < 2; c++) { const d = ir.getChannelData(c); for (let i = 0; i < d.length; i++) d[i] = rnd() * pow(1 - i / d.length, 3.2) * (i < sr * .012 ? 0 : 1); } const rev = ac.createConvolver(); rev.buffer = ir; const rg = bus(.5); rev.connect(rg);
  const send = (n, a) => { const g = ac.createGain(); g.gain.value = a; n.connect(g); g.connect(rev); };
  const play = (b, t, v = 1, { rate = 1, pan = 0, to = fx, wet = .15 } = {}) => { if (t < 0) return; const s = ac.createBufferSource(); s.buffer = b; s.playbackRate.value = rate; const g = ac.createGain(); g.gain.value = v; const p = ac.createStereoPanner(); p.pan.value = pan; s.connect(g); g.connect(p); p.connect(to); if (wet) send(p, wet); s.start(t); };
  // ---------- efectos ----------
  const S = {
    hit: k => make('hit' + k, 1.5, x => { const L = lp(), M = lp(), B = bp(); let ph = 0; for (let i = 0; i < x.length; i++) { const t = i / sr, n = rnd(); ph += TAU * (38 + 150 * exp(-t * 17)) / sr; x[i] = tanh(2.2 * (sin(ph) * exp(-t * 4.2) * 1.0 + L(n, 900 * exp(-t * 9) + 140) * exp(-t * 6) * 2.4 + M(n, 6500) * exp(-t * 52) * 1.1 + B(n, 1500 + k * 420, .18) * exp(-t * 21) * .55)) * .8; } }),
    punch: k => make('punch' + k, .4, x => { const L = lp(), B = bp(); let ph = 0; for (let i = 0; i < x.length; i++) { const t = i / sr, n = rnd(); ph += TAU * (62 + 160 * exp(-t * 34)) / sr; x[i] = tanh(2 * (sin(ph) * exp(-t * 13) + L(n, 2600 * exp(-t * 24) + 260) * exp(-t * 19) * 1.9 + B(n, 1700 + k * 260, .2) * exp(-t * 40) * .6)) * .7; } }),
    boom: () => make('boom', 3.4, x => { const L = lp(), M = lp(); let ph = 0; for (let i = 0; i < x.length; i++) { const t = i / sr, n = rnd(); ph += TAU * (30 + 90 * exp(-t * 6)) / sr; const cr = hash(Math.floor(t * 38)) > .7 ? 1 : .35; x[i] = tanh(1.9 * (sin(ph) * exp(-t * 1.7) + L(n, 1400 * exp(-t * 2.6) + 90) * exp(-t * 1.5) * 3 * (.6 + .4 * cr) + M(n, 5200) * exp(-t * 15))) * .85; } }),
    mega: () => make('mega', 6, x => { const L = lp(), M = lp(); let ph = 0; for (let i = 0; i < x.length; i++) { const t = i / sr, n = rnd(); ph += TAU * (24 + 120 * exp(-t * 5)) / sr; x[i] = tanh(2.5 * (sin(ph) * exp(-t * .9) + L(n, 2300 * exp(-t * 1.5) + 70) * exp(-t * .8) * 2.8 + M(n, 8000) * exp(-t * 9) * .9)) * .9; } }),
    whoosh: () => make('whoosh', .55, x => { const B = bp(); for (let i = 0; i < x.length; i++) { const u = i / x.length; x[i] = B(rnd(), 350 + 2600 * sin(u * PI) ** 2, .25) * sin(u * PI) ** 2 * .9; } }),
    zip: () => make('zip', .3, x => { const B = bp(); let p = 0; for (let i = 0; i < x.length; i++) { const u = i / x.length; p += TAU * (2600 - 2100 * u) / sr; x[i] = (B(rnd(), 5200 - 4000 * u, .2) * .6 + sin(p) * .22) * sin(u * PI) ** .6; } }),
    step: () => make('step', 1.1, x => { const L = lp(); let ph = 0; const f = [212, 347, 521, 790]; for (let i = 0; i < x.length; i++) { const t = i / sr; ph += TAU * (36 + 70 * exp(-t * 22)) / sr; let m = 0; f.forEach((q, j) => m += sin(TAU * q * t) * exp(-t * (9 + j * 5))); x[i] = tanh(1.7 * (sin(ph) * exp(-t * 6) + L(rnd(), 500) * exp(-t * 12) * 1.6 + m * .13)); } }),
    servo: () => make('servo', .8, x => { let p = 0, q = 0; for (let i = 0; i < x.length; i++) { const u = i / x.length, f = 210 + 260 * sin(u * PI) + 40 * sin(u * 60); p += TAU * f / sr; q += TAU * f * 3.01 / sr; x[i] = sin(p + 1.8 * sin(q)) * .3 * sin(u * PI) ** .5; } }),
    visor: () => make('visor', 2.2, x => { let p = 0; for (let i = 0; i < x.length; i++) { const t = i / sr; p += TAU * (320 + 1500 * (1 - exp(-t * 16))) / sr; x[i] = (sin(p) + .5 * sin(p * 1.503) + .35 * sin(p * 2.76)) * exp(-t * 2.3) * .32 * min(1, t * 90); } }),
    charge: d => make('charge' + d, d, x => { const B = bp(); let p = 0; for (let i = 0; i < x.length; i++) { const t = i / sr, u = t / d; p += (60 + 520 * u * u) / sr; const w = (p % 1) * 2 - 1; x[i] = (B(w + rnd() * .5, 300 + 3200 * u, .3) * .5 + sin(TAU * p * 2) * .2) * u ** 1.4 * (.75 + .25 * sin(TAU * t * (9 + 22 * u))); } }),
    jet: d => make('jet' + d, d, x => { const L = lp(), B = bp(); for (let i = 0; i < x.length; i++) { const t = i / sr, n = rnd(), e = min(1, t * 9) * min(1, (d - t) * 1.6); x[i] = tanh(1.6 * (L(n, 420 + 700 * exp(-t * 3)) * 3 + B(n, 1500 + 700 * sin(t * 5), .5) * .35)) * .55 * e; } }),
    fall: d => make('fall' + d, d, x => { const B = bp(); let p = 0; for (let i = 0; i < x.length; i++) { const u = i / x.length; p += TAU * (1900 - 1450 * u) / sr; x[i] = (B(rnd(), 500 + 1700 * u, .4) * (.3 + .7 * u) + sin(p) * .13) * min(1, u * 8); } }),
    riser: d => make('riser' + d, d, x => { const B = bp(); let p = 0; for (let i = 0; i < x.length; i++) { const u = i / x.length; p += (110 * pow(2, u * 2)) / sr; x[i] = (B(rnd(), 700 + 5200 * u * u, .3) * .5 + (((p % 1) + (p * 1.007 % 1) + (p * 1.5 % 1)) - 1.5) * .16) * u * u; } }),
    tink: () => make('tink', .7, x => { for (let i = 0; i < x.length; i++) { const t = i / sr; x[i] = (sin(TAU * 2350 * t) + .6 * sin(TAU * 3790 * t) + .4 * sin(TAU * 5230 * t)) * exp(-t * 11) * .22; } }),
    clang: () => make('clang', 3.2, x => { const f = [186, 311, 437, 683, 1021, 1547, 2210]; for (let i = 0; i < x.length; i++) { const t = i / sr; let m = 0; f.forEach((q, j) => m += sin(TAU * q * t + j) * exp(-t * (1 + j * .7))); x[i] = m * .15; } }),
    shard: () => make('shard', 1.4, x => { for (let k = 0; k < 9; k++) { const a = Math.floor(hash(k) * .7 * sr), f = 2600 + 4600 * hash(k + 9); for (let i = a; i < x.length; i++) { const t = (i - a) / sr; if (t > .5) break; x[i] += sin(TAU * f * t) * exp(-t * 17) * .16; } } }),
    glass: () => make('glass', 1.8, x => { const L = lp(); for (let k = 0; k < 60; k++) { const a = Math.floor(hash(k) ** 1.6 * 1.2 * sr), f = 1900 + 6000 * hash(k + 9); for (let i = a; i < min(x.length, a + sr * .25); i++) { const t = (i - a) / sr; x[i] += sin(TAU * f * t) * exp(-t * 28) * .1; } } for (let i = 0; i < sr * .3; i++) x[i] += rnd() * exp(-i / sr * 22) * .5; }),
    clench: () => make('clench', .35, x => { const B = bp(); for (let i = 0; i < x.length; i++) { const t = i / sr; x[i] = B(rnd() * (hash(Math.floor(t * 190)) > .6 ? 1 : 0), 700, .3) * exp(-t * 10) * 1.5; } }),
    crackle: () => make('crackle', .9, x => { const B = bp(); for (let i = 0; i < x.length; i++) { const t = i / sr; x[i] = B(rnd() * (hash(Math.floor(t * 90)) > .75 ? 1 : .03), 3300, .25) * exp(-t * 3) * 1.1; } }),
    heart: () => make('heart', .8, x => { for (const [a, v] of [[0, 1], [.24, .7]]) { let p = 0; for (let i = Math.floor(a * sr); i < x.length; i++) { const t = i / sr - a; p += TAU * (42 + 34 * exp(-t * 30)) / sr; x[i] += sin(p) * exp(-t * 15) * v; } } }),
    ring: () => make('ring', 3, x => { for (let i = 0; i < x.length; i++) { const t = i / sr; x[i] = sin(TAU * 3140 * t) * .05 * min(1, t * 3) * exp(-t * .9); } }),
    // batería
    taiko: () => make('taiko', 1.3, x => { const L = lp(); let p = 0; for (let i = 0; i < x.length; i++) { const t = i / sr; p += TAU * (66 + 62 * exp(-t * 24)) / sr; x[i] = tanh(1.8 * (sin(p) * exp(-t * 5) + sin(p * 1.59) * exp(-t * 9) * .4 + L(rnd(), 1800) * exp(-t * 42) * 1.3)) * .85; } }),
    kick: () => make('kick', .32, x => { let p = 0; for (let i = 0; i < x.length; i++) { const t = i / sr; p += TAU * (48 + 210 * exp(-t * 46)) / sr; x[i] = tanh(2 * sin(p) * exp(-t * 11)) + rnd() * exp(-t * 320) * .3; } }),
    snare: () => make('snare', .3, x => { const B = bp(); for (let i = 0; i < x.length; i++) { const t = i / sr; x[i] = B(rnd(), 2600, .9) * exp(-t * 17) * 1.1 + sin(TAU * 188 * t) * exp(-t * 26) * .6; } }),
    hat: () => make('hat', .07, x => { let q = 0; for (let i = 0; i < x.length; i++) { const n = rnd(); x[i] = (n - q) * exp(-i / sr * 75) * .32; q = n; } }),
    crash: () => make('crash', 2.2, x => { let q = 0; for (let i = 0; i < x.length; i++) { const n = rnd(); x[i] = (n - q * .8) * exp(-i / sr * 2.2) * .33; q = n; } }),
    wood: () => make('wood', .5, x => { for (let i = 0; i < x.length; i++) { const t = i / sr; x[i] = (sin(TAU * 640 * t) * exp(-t * 24) + sin(TAU * 1010 * t) * exp(-t * 38) * .5) * .8; } }),
    koto: m => make('koto' + m, 2.4, x => { const f = 440 * pow(2, (m - 69) / 12), N = Math.round(sr / f), d = new Float32Array(N); for (let i = 0; i < N; i++) d[i] = rnd() * (i < N / 2 ? 1 : .4); let k = 0, y = 0; for (let i = 0; i < x.length; i++) { const a = d[k], b = d[(k + 1) % N]; y = (a * .62 + b * .38) * .9965; d[k] = y; x[i] = a * .55; k = (k + 1) % N; } }),
  };
  progress(.2);
  for (const s of SND) { const v = s.v, pan = clamp((hash(s.t * 3.1) - .5) * .5, -.3, .3); switch (s.k) {
    case 'hit': play(S.hit(Math.floor(hash(s.t) * 3)), s.t, v * (s.far ? .5 : 1), { rate: s.far ? 1.25 : .92 + .16 * hash(s.t + 1), pan, wet: s.far ? .6 : .28 }); if (s.big) { play(S.boom(), s.t, .42 * v); play(S.punch(1), s.t, .7 * v); } break;
    case 'punch': play(S.punch(Math.floor(hash(s.t) * 4)), s.t, v * .8, { rate: .85 + .35 * hash(s.t * 2), pan, wet: .12 }); break;
    case 'charge': case 'jet': case 'fall': case 'riser': play(S[s.k](s.d || 2), s.t, v * .55); break;
    case 'silence': play(S.ring(), s.t, 1); break; case 'land': play(S.step(), s.t, 1); play(S.boom(), s.t, .4); break;
    default: play(S[s.k](), s.t, v * (s.k === 'mega' ? 1.1 : .75), { wet: s.k === 'step' ? .3 : .25 }); } }
  play(S.mega(), 14.25, 1.1); play(S.glass(), 32.2, .9); play(S.boom(), 32.2, .6); play(S.boom(), 56.3, .8); play(S.glass(), 78.4, .7, { wet: .5 }); play(S.jet(2), 12.15, .7); play(S.wood(), 41.2, .5, { wet: .5 }); play(S.boom(), 104.15, .6);
  // ambiente: viento y cigarras del atardecer
  const nb = make('nb', 4, x => { for (let i = 0; i < x.length; i++) x[i] = rnd(); }); const wind = ac.createBufferSource(); wind.buffer = nb; wind.loop = true; const wf = ac.createBiquadFilter(); wf.type = 'bandpass'; wf.frequency.value = 380; wf.Q.value = .7; const wg = ac.createGain(); wind.connect(wf); wf.connect(wg); wg.connect(amb); wind.start(0); wg.gain.setValueAtTime(.0, 0); for (const [t, g] of [[1, .22], [11, .16], [27, .3], [33, .14], [60, .22], [70, .5], [74, .5], [75, .3], [80, .18], [98, .2], [106, .34], [119, .2], [120, 0]]) wg.gain.linearRampToValueAtTime(g, t); for (let t = 0; t < 120; t += 2.7) wf.frequency.linearRampToValueAtTime(300 + 380 * hash(t), t);
  const cic = make('cic', 2.6, x => { let p = 0; for (let i = 0; i < x.length; i++) { const t = i / sr, u = t / 2.6, r = 9 + 8 * u; p += TAU * (3650 - 260 * u) / sr; x[i] = sin(p + .5 * sin(p * .5)) * max(0, sin(TAU * r * t)) ** 2 * sin(u * PI) * .12; } }); for (const t of [.6, 3.4, 6.1, 8.5, 107, 110.2, 113.6]) play(cic, t, .8, { pan: hash(t) - .5, to: amb, wet: .5 });
  // ---------- música ----------
  const hz = m => 440 * pow(2, (m - 69) / 12), koto = (t, m, v = .5, pan = 0) => play(S.koto(m), t, v * 1.9, { to: mus, wet: .4, pan });
  const drive = ac.createWaveShaper(); const cv = new Float32Array(1024); for (let i = 0; i < 1024; i++) cv[i] = tanh((i / 512 - 1) * 5.5); drive.curve = cv; const gl = ac.createBiquadFilter(); gl.type = 'lowpass'; gl.frequency.value = 3300; const gh = ac.createBiquadFilter(); gh.type = 'highpass'; gh.frequency.value = 95; const gg = ac.createGain(); gg.gain.value = .2; drive.connect(gl); gl.connect(gh); gh.connect(gg); gg.connect(mus); send(gg, .12);
  const osc = (t, d, m, v, type, det, to, a = .006, r = .05) => { const o = ac.createOscillator(); o.type = type; o.frequency.value = hz(m); o.detune.value = det; const g = ac.createGain(); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(v, t + a); g.gain.setValueAtTime(v, max(t + a, t + d - r)); g.gain.linearRampToValueAtTime(0, t + d); o.connect(g); g.connect(to); o.start(t); o.stop(t + d + .02); return o; };
  const gtr = (t, d, m) => { for (const [i, q] of [[0, -7], [7, 5], [12, 9]]) osc(t, d, m + i, .28, 'sawtooth', q, drive); };
  const bl = ac.createBiquadFilter(); bl.type = 'lowpass'; bl.frequency.value = 620; const bg = ac.createGain(); bg.gain.value = .42; bl.connect(bg); bg.connect(mus); const bass = (t, d, m) => { osc(t, d, m, .5, 'sawtooth', 0, bl); osc(t, d, m - 0, .5, 'square', 4, bl); };
  const ll = ac.createBiquadFilter(); ll.type = 'lowpass'; ll.frequency.value = 4200; const lg = ac.createGain(); lg.gain.value = .17; ll.connect(lg); lg.connect(mus); send(lg, .35); const dl = ac.createDelay(1); dl.delayTime.value = .28; const dg = ac.createGain(); dg.gain.value = .3; lg.connect(dl); dl.connect(dg); dg.connect(mus);
  const lead = (t, d, m, v = .5) => { for (const q of [-9, 0, 8]) { const o = osc(t, d, m, v, 'sawtooth', q, ll, .012, .04); if (d > .3) for (let k = 0; k < d * 12; k++) o.detune.linearRampToValueAtTime(q + 16 * sin(k * 1.6) * min(1, k / 4), t + .14 + k / 12); } };
  const pl = ac.createBiquadFilter(); pl.type = 'lowpass'; pl.frequency.value = 1500; const pg = ac.createGain(); pg.gain.value = .27; pl.connect(pg); pg.connect(mus); send(pg, .6); const pad = (t, d, ms, v = .3) => { for (const m of ms) for (const q of [-11, 7]) osc(t, d, m, v, 'sawtooth', q, pl, min(1.2, d * .35), min(1.4, d * .4)); };
  const dr = (n, t, v, o) => play(S[n](), t, v, { to: mus, wet: .1, ...o });
  // intro
  pad(.4, 6, [50, 57, 62, 65]); pad(6, 5.4, [46, 53, 62, 65]); [[1.4, 74], [1.9, 77], [2.4, 81], [3.4, 79], [3.9, 77], [4.4, 74], [5.6, 70], [6.1, 74], [6.6, 77], [7.6, 76], [8.1, 72], [8.6, 74], [9.6, 69]].forEach(([t, m], i) => koto(t, m, .5, i % 2 ? .25 : -.25)); koto(9.65, 62, .4); pad(10.9, 3.2, [38, 39, 45], .5); play(S.riser(2.1), 12.1, .6, { to: mus });
  // drones de tensión
  pad(15.6, 4.6, [38, 45, 50], .45); for (const [t, v] of [[17, .5], [18.6, .6], [19.2, .7], [19.5, .7], [19.7, .8], [19.85, .9]]) dr('taiko', t, v);
  // rótulo
  dr('crash', 20.02, .8); for (const t of [20.02, 20.4, 20.77, 21.15, 21.52, 21.71, 21.9, 22.09]) dr('taiko', t, 1, { rate: t > 21.6 ? 1.2 : 1 }); gtr(20.02, 1.1, 38); gtr(21.15, 1.2, 41); lead(20.02, .7, 74, .5); lead(20.77, .36, 77, .5); lead(21.15, 1.1, 81, .5); pad(20, 2.4, [50, 57, 62, 65, 69], .5);
  pad(22.4, 4.7, [38, 45, 51], .4); [[22.9, 74], [23.4, 75], [24.5, 69], [25.6, 74], [26.1, 75]].forEach(([t, m]) => koto(t, m, .42)); for (let i = 0; i < 5; i++) play(S.heart(), 23 + i * .85, .55, { to: mus });
  // tema de combate, 160 ppm
  const B = .375, prog = [46, 48, 45, 50], mel = [[74, 0, 77, 0, 81, 0, 79, 77], [79, 0, 0, 76, 72, 0, 76, 0], [81, 0, 0, 79, 76, 0, 72, 0], [74, 0, 77, 79, 81, 0, 0, 0], [82, 0, 81, 0, 77, 0, 74, 77], [79, 0, 81, 0, 84, 0, 79, 0], [81, 0, 85, 0, 88, 0, 85, 0], [86, 0, 0, 0, 81, 0, 86, 0]];
  const bars = (t0, n, o = {}) => { for (let b = 0; b < n; b++) { const t = t0 + b * 4 * B, r = prog[b % 4] + (o.up || 0), q = r > 47 ? r - 12 : r; if (b % 4 === 0) dr('crash', t, .6); for (let i = 0; i < 8; i++) { const u = t + i * B / 2; if (i % 2 === 0 || i === 3 || i === 7) dr('kick', u, .8); if (i === 2 || i === 6) dr('snare', u, .75); dr('hat', u, i % 2 ? .5 : .8); dr('hat', u + B / 4, .3); bass(u, B / 2 * .92, q - 12 + 12 * 0 + (q < 40 ? 12 : 0)); if (i % 4 === 0) gtr(u, B * (i ? .9 : 1.4), q - 0 > 47 ? q - 12 : q); else if (i !== 1) gtr(u, B * .22, q); }
      dr('taiko', t, .8); dr('taiko', t + B * 1.5, .55, { rate: 1.2 }); dr('taiko', t + B * 3, .6); if (b % 4 === 3) for (let k = 0; k < 6; k++) dr('taiko', t + B * 2.5 + k * B / 4, .5 + k * .08, { rate: 1.25 - k * .03 });
      const mj = [0, 0, 1, 1][b % 4]; pad(t, 4 * B + .1, [r + 12, r + 19, r + (mj ? 15 : 16)], .4);
      if (o.lead) { const L = mel[(b + (o.off || 0)) % 8]; for (let i = 0; i < 8; i++) if (L[i]) { let d = 1; while (i + d < 8 && !L[i + d]) d++; lead(t + i * B / 2, d * B / 2 * .95, L[i] + (o.up || 0), .5); if (o.koto) koto(t + i * B / 2, L[i] + (o.up || 0) - 12, .5); } } } };
  bars(27.0, 4); progress(.4);
  dr('crash', 33, .4); pad(33, 6.8, [38, 45, 50, 53], .35); koto(37.6, 74, .4); koto(38.1, 75, .4); koto(38.7, 69, .45);
  dr('taiko', 43.2, .7); dr('taiko', 43.4, .8); dr('taiko', 43.55, .9);
  bars(44.8, 6, { lead: 1 }); for (let i = 0; i < 9; i++) dr('taiko', 53.8 - .02 + (i - 8) * .09, .4 + i * .05, { rate: 1.2 });
  bars(54.0, 4, { lead: 1, off: 4 }); bars(60.0, 6, { lead: 1, koto: 1, up: 3 }); for (let i = 0; i < 9; i++) dr('taiko', 69 + i * .1, .5 + i * .04);
  // silencio frente al sol
  pad(70.2, 4.4, [62, 69, 74, 77], .26); koto(71, 86, .4); koto(72.1, 84, .36); koto(73.2, 81, .4); play(S.heart(), 73.4, .8); play(S.heart(), 74.1, .9);
  for (let i = 0; i < 24; i++) dr('taiko', 75.6 + i * .11, .35 + i * .025, { rate: 1 + .2 * hash(i) }); pad(75.4, 3, [38, 39, 45, 46], .6);
  // en el cráter
  pad(82, 5, [50, 57, 65], .28); [[82.4, 74], [83, 77], [83.6, 81], [84.9, 79], [85.5, 77], [86.1, 76], [86.8, 72], [87.6, 74]].forEach(([t, m]) => koto(t, m, .5)); pad(86.4, 6.3, [46, 53, 58, 62], .4); for (let i = 0; i < 16; i++) dr('taiko', 88.4 + i * .2625, .3 + i * .035);
  bars(92.6, 3, { lead: 1, koto: 1, off: 4, up: 2 });
  // onda y epílogo
  dr('crash', 99.6, .9); pad(99.7, 6.5, [46, 53, 58, 62, 65, 70], .55); [[100.6, 82], [101.2, 81], [101.8, 77], [102.6, 79]].forEach(([t, m]) => lead(t, .75, m, .34));
  pad(106, 4, [50, 57, 62, 65], .32); pad(109.8, 4, [46, 53, 58, 62], .32); pad(113.6, 3, [48, 55, 60, 64], .34); pad(116.4, 3.5, [50, 57, 62, 66, 69], .4);
  [[106.4, 74], [107, 77], [107.6, 81], [108.8, 79], [109.4, 77], [110, 74], [111.4, 70], [112, 74], [112.6, 77], [113.8, 76], [114.4, 79], [115, 84], [116.5, 86], [117.1, 81], [117.7, 78], [118.3, 74]].forEach(([t, m], i) => { koto(t, m, .55, i % 2 ? .25 : -.25); });
  // la música se aparta en los silencios y los golpes grandes
  const G = mus.gain, V0 = .62, cut = (a, b, lo, r = .5) => { G.setValueAtTime(V0, a - .02); G.linearRampToValueAtTime(lo, a); G.setValueAtTime(lo, b); G.linearRampToValueAtTime(V0, b + r); }; cut(14.2, 15.4, .06); cut(32.95, 33.3, .25); cut(53.93, 54.0, .1, .1); cut(70.0, 70.3, .02, .4); cut(74.8, 75.1, .08, .3); cut(78.25, 80.5, .02, 1); cut(97.0, 99.4, .0, .15); cut(104.1, 104.6, .3);
  progress(.55); const buf = await ac.startRendering(); progress(1); return buf;
}
