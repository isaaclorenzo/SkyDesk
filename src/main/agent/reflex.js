// Reflejos: órdenes cortas e inequívocas que se cumplen al instante, sin preguntar a ningún modelo.
// Ante la menor duda devuelve null y la petición sigue su camino normal. Pasan por las mismas reglas de seguridad.
import { findApp, isBrowser, norm } from './apps.js';

const SITES = {
  youtube: 'https://www.youtube.com/', gmail: 'https://mail.google.com/', google: 'https://www.google.com/', 'google maps': 'https://www.google.com/maps', 'google drive': 'https://drive.google.com/', drive: 'https://drive.google.com/',
  whatsapp: 'https://web.whatsapp.com/', 'whatsapp web': 'https://web.whatsapp.com/', netflix: 'https://www.netflix.com/', spotify: 'https://open.spotify.com/', twitch: 'https://www.twitch.tv/', instagram: 'https://www.instagram.com/',
  facebook: 'https://www.facebook.com/', tiktok: 'https://www.tiktok.com/', reddit: 'https://www.reddit.com/', github: 'https://github.com/', wikipedia: 'https://es.wikipedia.org/', amazon: 'https://www.amazon.es/', chatgpt: 'https://chatgpt.com/', claude: 'https://claude.ai/',
};
const SEARCH = {
  google: 'https://www.google.com/search?q=', internet: 'https://www.google.com/search?q=', youtube: 'https://www.youtube.com/results?search_query=', wikipedia: 'https://es.wikipedia.org/w/index.php?search=',
  'google maps': 'https://www.google.com/maps/search/', maps: 'https://www.google.com/maps/search/', amazon: 'https://www.amazon.es/s?k=',
};
const FOLDER = /^(?:carpeta (?:de )?)?(descargas|documentos|imagenes|fotos|musica|videos|papelera(?: de reciclaje)?|este equipo)$/;
const press = (keys, n = 1) => Array.from({ length: n }, () => ({ do: 'key', keys }));
const RULES = [
  [/^(sube|aumenta)(le)? (el |al )?volumen$/, () => press('volumeup', 5), 'Volumen subido.'],
  [/^(baja|reduce)(le)? (el |al )?volumen$/, () => press('volumedown', 5), 'Volumen bajado.'],
  // La tecla de silencio alterna. Subir y bajar un punto activa siempre el sonido, así que se sabe de dónde se parte.
  [/^(silencia|silencio|quita el (sonido|volumen))( el (pc|ordenador|sonido))?$/, () => [...press('volumeup'), ...press('volumedown'), ...press('volumemute')], 'Silenciado.'],
  [/^(vuelve a )?(activar?|poner|pon) el sonido$/, () => [...press('volumeup'), ...press('volumedown')], 'Sonido activado.'],
  [/^(pausa|reanuda|play|dale al play)( (la )?(musica|cancion|video))?$/, () => press('playpause'), 'Hecho.'],
  [/^((pon )?la )?siguiente cancion$|^(pasa|salta)( de)?( la)? cancion$/, () => press('nexttrack'), 'Siguiente canción.'],
  [/^((pon )?la )?(cancion anterior|anterior cancion)$/, () => press('prevtrack'), 'Canción anterior.'],
  [/^(muestra|ensename|ve al|ir al)( el)? escritorio$/, () => press('win+d'), 'Aquí tienes el escritorio.'],
  [/^(pon|mueve|coloca|manda)(la|lo)?( (esta|la) ventana)? a la izquierda$/, () => press('win+left'), 'Hecho.'],
  [/^(pon|mueve|coloca|manda)(la|lo)?( (esta|la) ventana)? a la derecha$/, () => press('win+right'), 'Hecho.'],
  [/^maximiza( la| esta)?( ventana)?$/, () => press('win+up'), 'Hecho.'],
  [/^(baja|desplazate hacia abajo)( un poco)?( mas)?$/, () => [{ do: 'scroll', direction: 'down', amount: 5 }], ''],
  [/^(sube|desplazate hacia arriba)( un poco)?( mas)?$/, () => [{ do: 'scroll', direction: 'up', amount: 5 }], ''],
  [/^deshaz(lo)?$/, () => press('ctrl+z'), 'Deshecho.'],
  [/^rehaz(lo)?$/, () => press('ctrl+y'), 'Hecho.'],
  [/^copia(lo)?( (esto|eso|lo seleccionado|la seleccion))?$/, () => press('ctrl+c'), 'Copiado.'],
  [/^pega(lo)?( (aqui|esto))?$/, () => press('ctrl+v'), 'Pegado.'],
  [/^selecciona(lo)? todo$/, () => press('ctrl+a'), 'Hecho.'],
  [/^(abre )?(una )?(nueva pestana|pestana nueva)$/, () => press('ctrl+t'), 'Hecho.'],
  [/^cierra (la|esta) pestana$/, () => press('ctrl+w'), 'Pestaña cerrada.'],
  [/^(reabre|recupera|vuelve a abrir) la (ultima )?pestana( cerrada)?$/, () => press('ctrl+shift+t'), 'Hecho.'],
  [/^(cierra|quita) (la|esta) ventana$/, () => press('alt+f4'), 'Hecho.'],
  [/^(ve|vuelve|ir) (hacia )?atras$/, () => press('alt+left'), 'Hecho.'],
  [/^(recarga|actualiza)( la (pagina|web))?$/, () => press('f5'), 'Hecho.'],
  [/^(pon(lo)? (a|en) )?pantalla completa$/, () => press('f11'), 'Hecho.'],
  [/^(haz|toma|saca|guarda) una captura( de (la )?pantalla)?$/, () => press('win+printscreen'), 'Captura guardada en Imágenes, en Capturas de pantalla.'],
  [/^(que hora es|dime (que|la) hora( es)?)$/, () => [], () => `Son las ${new Date().toLocaleTimeString('es-ES', { hour: '2-digit', minute: '2-digit' })}.`],
  [/^(que (dia|fecha) es( hoy)?|a que (dia )?estamos( hoy)?)$/, () => [], () => `Hoy es ${new Date().toLocaleDateString('es-ES', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' })}.`],
];

const bare = (text) => String(text).trim().replace(/^[¡¿\s]+|[\s.!?…]+$/g, '').replace(/^(oye|hola|ok|vale)[,\s]+/i, '').replace(/^skydesk[,\s]+/i, '').replace(/[,\s]+por favor$/i, '').replace(/^por favor[,\s]+/i, '').trim();

async function single(raw, apps) {
  const q = norm(raw);
  if (!q || q.length > 90) return null;
  for (const [re, actions, final] of RULES) if (re.test(q)) return { actions: actions(), final: (typeof final === 'function' ? final() : final) || 'Hecho.', quiet: !final };

  const find = /^busca(?:me)?\s+(.+)\s+en\s+(.+)$/i.exec(raw);
  const base = find && Object.hasOwn(SEARCH, norm(find[2])) && SEARCH[norm(find[2])];
  if (base && !/\s(y|e)\s+(\p{L}+(a|e)|\p{L}+(lo|la|me))\b/iu.test(find[1])) return { actions: [{ do: 'open_url', target: base + encodeURIComponent(find[1].trim()) }], final: `Buscando ${find[1].trim()}.` };

  const open = /^(?:abre(?:me)?|abrir|inicia|lanza|open)\s+(?:(?:el|la|los|las|mis?|un|una|the)\s+)?(?:(?:app|aplicacion|programa|web|pagina)\s+(?:de\s+)?)?(.+)$/.exec(q)?.[1];
  // «Abre X y haz Y», o un archivo o carpeta concretos, son cosa del modelo.
  if (!open || open.length > 40 || /[,;:/\\]|\s(y|e|and|en|con|que|para)\s|\.\w{2,4}$/.test(open)) return null;
  const folder = FOLDER.exec(open)?.[1];
  if (folder) return { actions: [{ do: 'open_app', target: folder }], final: 'Aquí lo tienes.', opens: folder };
  if (isBrowser(open)) return { actions: [{ do: 'open_app', target: 'navegador' }], final: 'Aquí tienes el navegador.', opens: 'internet' };
  const app = findApp(await apps().catch(() => []), open, true);
  if (app) return { actions: [{ do: 'open_app', target: app.Name }], final: `Aquí tienes ${app.Name}.`, opens: app.Name };
  if (Object.hasOwn(SITES, open)) return { actions: [{ do: 'open_url', target: SITES[open] }], final: 'Aquí lo tienes.', opens: open };
  return null;
}

/**
 * Una orden o varias seguidas: «abre Spotify y sube el volumen». Si solo se entiende el principio, y es abrir algo, se
 * hace ya y partial dice qué: el modelo sigue con la ventana delante.
 * @param {string} text lo que ha pedido el usuario
 * @param {() => Promise<{Name,AppID}[]>} apps menú Inicio
 * @returns {Promise<{actions:object[], final:string, quiet?:boolean, partial?:string}|null>}
 */
export async function reflex(text, apps) {
  const raw = bare(text);
  const whole = await single(raw, apps);
  if (whole || raw.length > 600) return whole;
  const parts = raw.split(/\s*;\s*|\s*,?\s+(?:y|e)\s+(?:(?:luego|después|despues|también|tambien)\s+)?|\s*,\s*(?:(?:luego|después|despues)\s+)?/i).filter(Boolean);
  if (parts.length < 2 || parts.length > 8) return null;
  const done = [];
  for (const [i, part] of parts.entries()) {
    const last = done.at(-1);
    const site = last?.opens && Object.hasOwn(SEARCH, norm(last.opens)) && /^busca(me)?\s/i.test(part) && !/\sen\s/i.test(part);
    let r = await single(site ? `${part} en ${last.opens}` : bare(part), apps);
    // Lo seleccionado está en la ventana de antes, no en la que se acaba de abrir.
    if (last && r?.actions.some((a) => a.keys === 'ctrl+c')) return null;
    if (r && site) done.pop(); // buscar ya abre la página
    // «Abre Word y Excel»: el verbo vale para los dos, pero solo si lo que sigue es una app con ese mismo nombre.
    if (!r && last?.opens) r = await single(`abre ${part}`, apps);
    if (!r) {
      // Solo se adelanta abrir cosas, y si lo que sigue no se desdice ni pide abrirlas de otra manera.
      const rest = norm(parts.slice(i).join(' '));
      if (!done.length || !done.every((d) => d.opens) || /^(no|sin|pero|si|cuando|mejor|espera|digo|perdon)\b|\ben (el )?(google )?(chrome|edge|firefox|brave|opera|navegador|modo)\b/.test(rest)) return null;
      return { actions: done.flatMap((d) => d.actions), partial: `abrir ${done.map((d) => d.opens).join(' y ')}` };
    }
    done.push(r);
  }
  return { actions: done.flatMap((d) => d.actions), final: done.length === 1 ? done[0].final : 'Hecho.', quiet: done.every((d) => d.quiet) };
}

/** Rutinas del usuario: «nombre = orden; orden; …». Devuelve las órdenes si lo dicho es el nombre de una. */
export function routine(text, list = []) {
  const q = norm(bare(text)).replace(/^(pon|activa|inicia|haz|ejecuta|empieza)( (el|la|mi|con el|con la))? /, '');
  for (const line of list) {
    const i = line.indexOf('=');
    if (i > 0 && line.slice(i + 1).trim() && [q, norm(bare(text))].includes(norm(bare(line.slice(0, i))))) return line.slice(i + 1).trim();
  }
  return null;
}

/** «Cuando diga modo trabajo, abre Outlook y Teams» → { name, steps } */
export function teach(text) {
  const m = /^(?:cada vez que|cuando) (?:te )?diga[:,\s]+["«“']?([^"»”',:=]{2,40}?)["»”']?\s*[,:]\s*(?:quiero que\s+)?([^=]{4,400})$/i.exec(bare(text));
  return m && { name: m[1].trim(), steps: m[2].trim().replace(/\s*\n\s*/g, '; ') };
}
