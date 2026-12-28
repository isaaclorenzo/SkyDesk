// Vocabulario de dirección: encuadres, movimientos, ritmo, paletas, tarjeta de variación y fichas de puesta en escena.

// rank: 0 = lo más cerca, 4 = lo más lejos. bold: ángulo atrevido.
const S = (rank, opt = {}) => ({ rank, ...opt });
export const SIZES = {
  'EXTREME CLOSE-UP': S(0), CLOSE: S(1), 'CLOSE TWO-SHOT': S(1), 'SIDE-ON CLOSE': S(1, { side: true }),
  MEDIUM: S(2), 'LOW ANGLE MEDIUM': S(2), 'MEDIUM TWO-SHOT': S(2),
  WIDE: S(3), 'LOW WIDE': S(3), 'HIGH WIDE': S(3), 'SIDE-ON WIDE': S(3, { side: true }), 'EXTREME WIDE': S(4),
  'LOW ANGLE': S(2), 'STEEP LOW ANGLE': S(2), 'EXTREME LOW ANGLE': S(2, { bold: true }),
  'HIGH ANGLE': S(3), 'STEEP HIGH ANGLE': S(3, { bold: true }), 'TOP-DOWN': S(3, { bold: true }),
  'BODY CAMERA': S(1, { bold: true }), 'FLOOR CAMERA': S(2, { bold: true }), 'OVER-THE-SHOULDER': S(2, { bold: true }),
  POV: S(2, { bold: true }), 'DUTCH ANGLE': S(2, { bold: true }), 'FOREGROUND FRAME': S(2, { bold: true }),
};
export const MOVES = ['LOCKED', 'PUSH-IN', 'FAST PUSH-IN', 'SLOW PUSH-IN', 'PULL-BACK REVEAL', 'WHIP PAN', 'CRANE UP', 'CRANE DOWN', 'QUARTER ORBIT', 'TRACKING', 'HANDHELD', 'TILT UP', 'TILT DOWN'];

/** Reconoce el encuadre aunque lleve añadidos: «OVER-THE-SHOULDER past LIN» → OVER-THE-SHOULDER. */
export function sizeOf(text = '') {
  const t = String(text).toUpperCase();
  const k = Object.keys(SIZES).sort((a, b) => b.length - a.length).find((x) => t.includes(x));
  return k ? { key: k, ...SIZES[k] } : null;
}

export const TEMPOS = {
  auto: { name: 'Auto', per: null },
  one_take: { name: 'Una toma', per: Infinity },
  slow: { name: 'Lento', per: 3.5 },
  steady: { name: 'Sostenido', per: 2.5 },
  fast: { name: 'Rápido', per: 1.75 },
  rapid: { name: 'Trepidante', per: 1.25 },
};
export const PACES = { action: 1.75, calm: 3 };

/** Cuántos planos pide una duración con ese ritmo. */
export function shotCount(seconds, tempo = 'auto', pace = 'calm') {
  const per = TEMPOS[tempo]?.per ?? PACES[pace] ?? PACES.calm;
  if (per === Infinity) return 1;
  return Math.max(tempo === 'slow' ? Math.min(2, Math.floor(seconds / 1.5)) || 1 : 1, Math.round(seconds / per));
}

export const DIRECTIONS = { auto: 'Auto', fight: 'Pelea', romance: 'Romance', family: 'Familia', thriller: 'Suspense' };
export const FPS = { 8: 'a treses, artesanal', 12: 'a doses, la cadencia clásica', 16: 'más suave, aún animación', 24: 'a unos, fluido' };

// Colores propios para los mismos estados de ánimo y estaciones.
const P = (name, en, colors) => ({ name, en, colors: colors.split(' ') });
export const PALETTES = {
  joy: P('Alegría', 'sun yellow, coral and open-sky blue', '#ffcf33 #ff8a5c #f25f7a #46b9ee #fff5dd'),
  sadness: P('Tristeza', 'rainy blue-greys with tired teal', '#212d46 #43617f #7390a8 #adc1cf #e1e8ed'),
  calm: P('Calma', 'sage, haze and warm sand', '#668782 #92b6a6 #cadbce #f2ead8 #d6c19c'),
  rage: P('Furia', 'soot black, blood red and live ember', '#100c0c #610d10 #bf1a27 #fa5310 #ffb52a'),
  fear: P('Miedo', 'sickly green shadow under cold moonlight', '#080b0e #142621 #33523f #7e9c7d #ccd4c5'),
  romance: P('Romance', 'wine, rose and candle gold', '#59132f #a11d42 #f57a90 #ffd0d6 #f3c477'),
  nostalgia: P('Nostalgia', 'faded print: sepia, dusty teal, cream', '#6a503c #ae8a68 #e3cab0 #8ba49d #f3ebd6'),
  mystery: P('Misterio', 'indigo and violet smoke with one icy light', '#0d0d22 #261b47 #61568f #a18bc3 #bdf0e4'),
  hope: P('Esperanza', 'peach dawn opening over cool blue', '#26385f #6080b3 #f4bc66 #f8dac6 #fff7ea'),
  lonely: P('Soledad', 'empty-street greys and one far window', '#121519 #2e3641 #5c6670 #9da7ae #f0c17f'),
  spring: P('Primavera en flor', 'blossom pink, new leaf and pale sky', '#ffcbd9 #ffb2cb #b9e3c6 #79c59f #d0effd'),
  summer: P('Pleno verano', 'turquoise sea, hot sand and deep green', '#08b0d3 #93deed #ffe6a0 #fcb514 #31694c'),
  autumn: P('Otoño dorado', 'rust, amber, olive and wet bark', '#99330f #d66522 #eca20c #7b7a38 #3d2c21'),
  winter: P('Invierno profundo', 'blue snow shadow and a low pale sun', '#122a42 #436e92 #adcce0 #ebf4f9 #f5d8ab'),
  rain: P('Día lluvioso', 'wet asphalt greys and one red umbrella', '#1e2731 #3e4c5b #728797 #bbc8d1 #ce4f5f'),
  storm: P('Tormenta', 'bruised violet cloud split by white light', '#100d1c #2c2548 #4d4c7b #9091c1 #f4f6fe'),
  fog: P('Niebla matutina', 'soft greys melting into pale green', '#5c656b #8d989d #bbc4c4 #e0e6e3 #aab9a2'),
  blizzard: P('Ventisca', 'whiteout: ice, steel and frozen blue', '#f6faff #d8e6f1 #a0b9ca #627f95 #213548'),
  heat: P('Ola de calor', 'scorched orange, dust and bleached sky', '#782f10 #d44c14 #fd9330 #ffd9ab #fff3e5'),
  clear: P('Cielo despejado', 'clean blue, white cloud and meadow green', '#2286e0 #68b4f3 #e4f2fd #ffffff #7eb145'),
};

// Tarjeta de variación: solo rellena lo que el usuario deja abierto, para que dos pasadas de la misma idea no salgan iguales.
export const CARD = {
  place: ['a footbridge high over traffic', 'a stopped lift with a flickering panel', 'a night market packed with stalls', 'a flooded underpass', 'the deck of a moving ferry', 'a street of paper lanterns and scooters', 'a windy hillside of tall grass', 'a laundromat at closing time', 'a container port between stacked walls', 'a spiral stairwell with five landings'],
  weather: ['blue dawn, cold and still', 'hard noon heat, short shadows', 'golden hour, long shadows', 'blue hour, first lamps lit', 'deep night', 'heavy rain', 'slow falling snow', 'strong wind carrying leaves', 'thick fog', 'thunderstorm with distant lightning'],
  opening: ['a small detail already moving, very close', 'the main action already half done', 'an object flying straight at the lens', 'a view from directly above', 'what one character sees', 'a reflection in water, glass or metal', 'a dark shape against strong light', 'the ground, looking steeply up', 'a whip pan landing on the first action'],
  turn: ['the weaker one takes control', 'a visual joke at the worst moment', 'the scale changes suddenly', 'someone unexpected helps', 'it was a feint', 'the place itself takes part', 'a misunderstanding flips the scene', 'the hero must save the rival', 'one tiny object decides it'],
};
/** Saca una tarjeta sin repetir las líneas de la anterior. */
export function drawCard(last = {}, rnd = Math.random) {
  return Object.fromEntries(Object.entries(CARD).map(([k, list]) => {
    const free = list.filter((x) => x !== last[k]);
    return [k, free[Math.floor(rnd() * free.length)]];
  }));
}

// Fichas de puesta en escena: se elige una según lo que cambia en la escena, no según el decorado.
export const STAGING = {
  weight: { name: 'Peso', when: 'golpes, choques, objetos pesados', en: 'Decide what gives way. Show the load in the feet and hips before the arm moves, hold the frame steady on the contact, then follow the body it displaces until the new distance can be read. One contact per idea; its physical cost stays until the end.' },
  momentum: { name: 'Impulso', when: 'persecuciones, carreras, baile', en: 'Know the route first: who leads, by how much, and one landmark per turn. Keep the same screen direction across cuts; show the pivot when it reverses. Every shot changes the gap.' },
  everyday: { name: 'Gesto cotidiano', when: 'conversación, ternura, comedia', en: 'Decide what changes between the two and which small gesture gives it away. Show the listener as much as the speaker. A hand, a gaze or an empty chair tells it before the words do.' },
  transitions: { name: 'Paso', when: 'recuerdos, sueños, saltos de tiempo', en: 'Set an ordinary visual rule and break exactly one detail. Carry the same gesture, size and direction through the cut while the surroundings change.' },
  atmosphere: { name: 'Atmósfera', when: 'espera, clima, distancia', en: 'Choose one light event. Simple faces against a detailed place, one fixed landmark, one near layer for depth. Weather direction, wetness and light source never change without a cause.' },
};

export const SLOW_WORDS = /\b(slow(?:ly)?|gently|softly|creeps?|drifts?|slow[- ]motion|gradually|lazily)\b/i;
export const FAST_WORDS = /\b(snaps?|whips?|slams?|bursts?|launch(?:es)?|lunges?|smash(?:es)?|flash(?:es)?|dash(?:es)?|darts?|fires?|crash(?:es)?|leaps?|strikes?|spins?|split second|0\.\d ?s)\b/i;
export const ARTISTS = /\b(ghibli|miyazaki|shinkai|mappa|ufotable|madhouse|kyoto animation|toei|bones studio|studio trigger|gainax|wit studio|in the style of|al estilo de|pixar|disney)\b/i;
export const ROOFTOP = /\b(roof ?tops?|roofs?|helipads?|azoteas?|tejados?)\b/i;
