// El revisor: comprueba la dirección de una escena antes de gastar nada. No depende de ningún modelo.
import { sizeOf, SLOW_WORDS, FAST_WORDS, ARTISTS, ROOFTOP } from './gramatica.js';
import { wordCount } from './scene.js';

// Lo que se tarda en decir una línea, con holgura para abrir y cerrar la boca.
export function speechSeconds(text, language) {
  const cjk = (text.match(/[\u3040-\u30ff\u3400-\u9fff\uac00-\ud7af]/g) || []).length;
  const latin = wordCount(text.replace(/[\u3000-\u9fff\uac00-\ud7af]/g, ' '));
  return cjk / 7 + latin / (language === 'en' ? 2.8 : 2.6) + 0.3;
}

const similar = (a, b) => {
  const set = (s) => new Set(s.toLowerCase().match(/[a-zñáéíóú]{4,}/g) || []);
  const A = set(a), B = set(b);
  if (A.size < 5 || B.size < 5) return 0;
  return [...A].filter((x) => B.has(x)).length / Math.min(A.size, B.size);
};

export function lint(scene) {
  const out = [];
  const add = (level, code, msg, shot) => out.push({ level, code, msg, ...(shot ? { shot } : {}) });
  const { shots, duration: D } = scene;
  if (!shots.length) { add('error', 'sin_planos', 'La escena no tiene planos'); return out; }

  // Tiempos
  if (Math.abs(shots[0].from) > 0.01) add('error', 'inicio', 'El primer plano debe empezar en 0 s', 1);
  shots.forEach((s, i) => {
    if (!(s.to > s.from)) add('error', 'tiempo', `El plano ${s.n} no tiene una duración válida`, s.n);
    if (i && Math.abs(s.from - shots[i - 1].to) > 0.01) add('error', 'hueco', `Hay un ${s.from > shots[i - 1].to ? 'hueco' : 'solape'} entre los planos ${s.n - 1} y ${s.n}`, s.n);
  });
  if (Math.abs(shots.at(-1).to - D) > 0.05) add('error', 'final', `Los planos acaban en ${shots.at(-1).to} s y la escena dura ${D} s`, shots.length);
  const lo = Math.floor(scene.wanted * 0.6), hi = Math.ceil(scene.wanted * 1.5);
  if (shots.length < lo || shots.length > hi) add('aviso', 'ritmo', `Con este ritmo se esperan unos ${scene.wanted} planos y hay ${shots.length}`);

  // Cámara
  let bold = 0, moving = 0, side = 0, locked = 0, far = 0;
  shots.forEach((s, i) => {
    const z = sizeOf(s.size);
    if (!z) { add('error', 'encuadre', `El plano ${s.n} necesita un encuadre conocido («${s.size || 'vacío'}» no lo es)`, s.n); return; }
    bold += !!z.bold; side += !!z.side; far += z.rank === 4;
    if (s.move === 'LOCKED' || !s.move) locked++; else moving++;
    const prev = i && sizeOf(shots[i - 1].size);
    if (prev && prev.key === z.key) add('aviso', 'repite', `Los planos ${s.n - 1} y ${s.n} tienen el mismo encuadre: el corte parecerá un salto`, s.n);
    if (s.key && (z.rank >= 3 && !z.bold)) add('aviso', 'clave_lejos', `El plano ${s.n} es el momento clave y está lejos: acércalo o usa un ángulo atrevido`, s.n);
  });
  if (shots.length > 1) {
    const need = shots.length >= 5 ? 2 : 1;
    if (bold < need) add('aviso', 'angulos', `Falta algún ángulo atrevido (cenital, contrapicado extremo, subjetivo, sobre el hombro…): hay ${bold} y conviene ${need}`);
    if (moving < need) add('aviso', 'camara_quieta', 'La cámara casi no se mueve');
  }
  if (side > 1) add('aviso', 'perfil', 'Más de un plano de perfil aplana la escena: compón en profundidad');
  if (locked > 1 && shots.length > 2) add('aviso', 'fija', `${locked} planos con cámara fija: deja uno como mucho`);
  if (far > 2) add('aviso', 'lejano', 'Demasiados planos muy lejanos: los personajes quedan como puntos');
  if (shots.length > 2 && !shots.some((s) => s.key)) add('aviso', 'sin_clave', 'Marca qué plano es el momento clave: es el que más cuidado recibe');
  if (sizeOf(shots[0].size)?.rank >= 3 && shots[0].lines.length) add('aviso', 'arranque', 'Abrir en plano general con diálogo pierde al espectador: empieza por un detalle en movimiento', 1);

  // Acción
  const cast = new Set(scene.cast.map((c) => c.name.toUpperCase()));
  shots.forEach((s, i) => {
    const w = wordCount(s.action), max = s.key ? 75 : 45, secs = s.to - s.from;
    if (w < 6) add('aviso', 'pobre', `El plano ${s.n} cuenta muy poco: di qué se mueve y cómo termina`, s.n);
    if (w > max) add('aviso', 'largo', `El plano ${s.n} tiene ${w} palabras (máximo ${max}): el modelo añadirá planos por su cuenta`, s.n);
    if (secs < 1.2 - 1e-6) add('aviso', 'corto', `El plano ${s.n} dura ${secs.toFixed(1)} s: por debajo de 1,2 s casi ningún modelo lo respeta`, s.n);
    if (scene.pace === 'action' && SLOW_WORDS.test(`${s.action} ${s.move}`)) add('aviso', 'lento', `El plano ${s.n} usa palabras lentas en una escena de acción`, s.n);
    if (scene.pace === 'action' && s.key && !FAST_WORDS.test(s.action)) add('aviso', 'sin_golpe', `El momento clave (plano ${s.n}) necesita un verbo seco: snaps, slams, bursts…`, s.n);
    if (i && similar(s.action, shots[i - 1].action) > 0.7) add('aviso', 'doble', `Los planos ${s.n - 1} y ${s.n} cuentan lo mismo: el movimiento saldrá dos veces`, s.n);
    if (/cut to black|fade to black/i.test(s.action)) add('aviso', 'negro', `El plano ${s.n} pide un fundido a negro: hazlo en el montaje`, s.n);
    for (const l of s.lines) {
      if (!l.text) add('error', 'linea', `Hay una línea vacía en el plano ${s.n}`, s.n);
      if (!cast.has(l.who.toUpperCase())) add('error', 'quien', `En el plano ${s.n} habla «${l.who}», que no está en el reparto`, s.n);
    }
    const talk = s.lines.reduce((a, l) => a + speechSeconds(l.text, scene.language), 0);
    if (talk > secs + 0.15) add('aviso', 'no_cabe', `El diálogo del plano ${s.n} necesita unos ${talk.toFixed(1)} s y el plano dura ${secs.toFixed(1)}`, s.n);
    if (s.lines.length > 1 && scene.pace === 'calm') add('aviso', 'dos_voces', `Dos líneas en el plano ${s.n}: mejor una por plano, con la cara de quien habla`, s.n);
  });
  const lastKey = shots.findLastIndex((s) => s.key);
  if (scene.direction === 'fight' && lastKey >= 0 && shots.slice(lastKey + 1).some((s) => s.lines.length)) add('aviso', 'habla_tarde', 'Tras el último golpe nadie debería hablar: deja que lo cuente la imagen');

  // Contenido
  const all = [scene.action, scene.look?.look, scene.place?.look, ...scene.cast.map((c) => c.look), ...shots.map((s) => s.action)].join(' \n ');
  const art = all.match(ARTISTS);
  if (art) add('error', 'artista', `Quita «${art[0]}»: describe la técnica, no a un estudio o un autor`);
  const roof = [scene.action, scene.place?.look, ...shots.map((s) => s.action)].join(' ').match(ROOFTOP);
  if (roof) add('aviso', 'azotea', 'La azotea es el lugar al que recurren todos los modelos: si no la pide la historia, elige otro');
  if (!scene.light) add('aviso', 'luz', 'Di una sola luz para toda la escena o cambiará en cada corte');
  for (const c of scene.cast) {
    if (!c.look) add('error', 'sin_aspecto', `«${c.name}» no tiene descripción`);
    else if (wordCount(c.look) > 30) add('aviso', 'reparto_largo', `La descripción de ${c.name} tiene ${wordCount(c.look)} palabras: deja las que lo distinguen`);
  }
  if (scene.bans.length > 8) add('aviso', 'vetos', 'Más de 8 prohibiciones: el modelo acaba dibujando lo que nombras');
  return out;
}

export const hasErrors = (issues) => issues.some((i) => i.level === 'error');
