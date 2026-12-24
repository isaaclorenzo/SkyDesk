// Reflejos: órdenes cortas e inequívocas que se cumplen al instante, sin preguntar a ningún modelo.
// Ante la menor duda devuelve null y la petición sigue su camino normal. Pasan por las mismas reglas de seguridad.
import { findApp, norm } from './apps.js';

const SITES = {
  youtube: 'https://www.youtube.com/', gmail: 'https://mail.google.com/', google: 'https://www.google.com/', 'google maps': 'https://www.google.com/maps', 'google drive': 'https://drive.google.com/', drive: 'https://drive.google.com/',
  whatsapp: 'https://web.whatsapp.com/', 'whatsapp web': 'https://web.whatsapp.com/', netflix: 'https://www.netflix.com/', spotify: 'https://open.spotify.com/', twitch: 'https://www.twitch.tv/', instagram: 'https://www.instagram.com/',
  facebook: 'https://www.facebook.com/', tiktok: 'https://www.tiktok.com/', reddit: 'https://www.reddit.com/', github: 'https://github.com/', wikipedia: 'https://es.wikipedia.org/', amazon: 'https://www.amazon.es/', chatgpt: 'https://chatgpt.com/', claude: 'https://claude.ai/',
};
const SEARCH = {
  google: 'https://www.google.com/search?q=', internet: 'https://www.google.com/search?q=', youtube: 'https://www.youtube.com/results?search_query=', wikipedia: 'https://es.wikipedia.org/w/index.php?search=',
  'google maps': 'https://www.google.com/maps/search/', maps: 'https://www.google.com/maps/search/', amazon: 'https://www.amazon.es/s?k=',
};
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
  [/^maximiza( la| esta)?( ventana)?$/, () => press('win+up'), 'Hecho.'],
  [/^(baja|desplazate hacia abajo)( un poco)?( mas)?$/, () => [{ do: 'scroll', direction: 'down', amount: 5 }], ''],
  [/^(sube|desplazate hacia arriba)( un poco)?( mas)?$/, () => [{ do: 'scroll', direction: 'up', amount: 5 }], ''],
  [/^deshaz(lo)?$/, () => press('ctrl+z'), 'Deshecho.'],
];

/** @param {string} text lo que ha pedido el usuario. @param {() => Promise<{Name,AppID}[]>} apps menú Inicio */
export async function reflex(text, apps) {
  const raw = String(text).trim().replace(/^[¡¿\s]+|[\s.!?…]+$/g, '').replace(/^(oye|hola|ok|vale)[,\s]+/i, '').replace(/^skydesk[,\s]+/i, '').replace(/[,\s]+por favor$/i, '').replace(/^por favor[,\s]+/i, '').trim();
  const q = norm(raw);
  if (!q || q.length > 90) return null;
  for (const [re, actions, final] of RULES) if (re.test(q)) return { actions: actions(), final: final || 'Hecho.', quiet: !final };

  const find = /^busca(?:me)?\s+(.+)\s+en\s+(.+)$/i.exec(raw);
  const base = find && Object.hasOwn(SEARCH, norm(find[2])) && SEARCH[norm(find[2])];
  if (base && !/\s(y|e)\s+(\p{L}+(a|e)|\p{L}+(lo|la|me))\b/iu.test(find[1])) return { actions: [{ do: 'open_url', target: base + encodeURIComponent(find[1].trim()) }], final: `Buscando ${find[1].trim()}.` };

  const open = /^(?:abre(?:me)?|abrir|inicia|lanza|open)\s+(?:(?:el|la|los|las|mi|the)\s+)?(?:(?:app|aplicacion|programa|web|pagina)\s+(?:de\s+)?)?(.+)$/.exec(q)?.[1];
  // «Abre X y haz Y», o un archivo o carpeta concretos, son cosa del modelo.
  if (!open || open.length > 40 || /[,;:/\\]|\s(y|e|and|en|con|que|para)\s|\.\w{2,4}$/.test(open)) return null;
  const app = findApp(await apps().catch(() => []), open, true);
  if (app) return { actions: [{ do: 'open_app', target: app.Name }], final: `Aquí tienes ${app.Name}.` };
  if (Object.hasOwn(SITES, open)) return { actions: [{ do: 'open_url', target: SITES[open] }], final: 'Aquí lo tienes.' };
  return null;
}
