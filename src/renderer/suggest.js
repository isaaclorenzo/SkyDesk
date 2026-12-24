// Autocompletar de la caja: el resto de la frase aparece en gris y se acepta con Tab o con la flecha derecha.
const plain = (s) => [...String(s).normalize('NFC')].map((c) => c.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase() || c).join('');

/** Órdenes que se cumplen al instante, sin modelo. Una prueba comprueba que todas lo hacen. */
export const COMMANDS = [
  'abre el navegador', 'abre la carpeta de descargas', 'abre la carpeta de documentos', 'sube el volumen', 'baja el volumen', 'silencia el sonido', 'pausa la música', 'siguiente canción', 'cierra la pestaña', 'cierra la ventana',
  'recupera la última pestaña', 'maximiza la ventana', 'pon la ventana a la izquierda', 'pon la ventana a la derecha', 'muestra el escritorio', 'haz una captura de pantalla', 'copia lo seleccionado', 'qué hora es', 'qué día es hoy',
];
export const EXAMPLES = ['abre Spotify', 'resume esta página', 'busca vuelos a Lisboa', 'enséñame a hacerlo'];

/** Recorta por una palabra entera. */
export const brief = (t, n = 34) => { const s = String(t).replace(/\s+/g, ' ').trim(); return s.length <= n ? s : `${s.slice(0, n).replace(/\s+\S*$/, '')}…`; };

const OPEN = /^(.*(?:^|\s(?:y|e)\s+)(?:abre|abrir|inicia|lanza)\s+)(\S.*)$/i;

/** Junto a lo que es de Windows aparecen desinstaladores y manuales que nadie quiere abrir por error. */
const junk = (n) => /desinstal|uninstall|readme|ayuda|help|manual/i.test(n);

/**
 * @param {string} text lo escrito
 * @param {{past?:string[], routines?:string[], apps?:string[]}} from de dónde salen las propuestas, de lo más reciente a lo más antiguo
 * @returns {string} lo que falta por escribir, o ''
 */
export function suggest(text, { past = [], routines = [], apps = [] } = {}) {
  const t = String(text).normalize('NFC');
  if (t.trim().length < 2 || /\n/.test(t)) return '';
  const rest = (list, typed) => {
    const p = plain(typed);
    const hit = list.find((c) => c.length < 80 && !c.includes('\n') && c.length > typed.length && plain(c).startsWith(p));
    return hit ? hit.normalize('NFC').slice(typed.length) : '';
  };
  const names = routines.map((r) => r.split('=')[0].trim()).filter(Boolean);
  const whole = rest([...names, ...past, ...COMMANDS], t);
  if (whole) return whole;
  // «abre spo» → «abre Spotify», también tras «y».
  const m = OPEN.exec(t);
  return m && m[2].length > 1 ? rest([...apps].filter((a) => !junk(a)).sort((a, b) => a.length - b.length), m[2]) : '';
}
