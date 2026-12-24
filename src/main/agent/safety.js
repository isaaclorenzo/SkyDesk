// Reglas de seguridad. Se aplican en código, antes de cada acción: el modelo no puede saltárselas.
// assess() devuelve null (adelante), { block } (nunca) o { confirm } (pregunta al usuario).

const strip = (s) => String(s || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
const words = (list) => new RegExp(`(^|[^a-z0-9])(${list})(?=$|[^a-z0-9])`);

const RISKY = [
  [words('enviar|envia|mandar|send|reply|responder|reenviar|forward|submit'), 'enviar algo'],
  [words('publicar|publica|postear|post|publish|tuitear|tweet|compartir|share|subir|upload'), 'publicar o compartir algo'],
  [words('eliminar|elimina|borrar|borra|delete|remove|quitar|suprimir|descartar|discard|vaciar|empty|formatear|format|restablecer|reset|sobrescribir|overwrite|reemplazar|replace'), 'borrar o sustituir algo'],
  [words('comprar|compra|buy|purchase|pagar|pago|pay|checkout|order|pedido|suscribirse|suscribirme|subscribe|donar|donate|transferir|transfer|reservar|book|vender|sell|apostar|bet|tramitar'), 'una compra, pago o transferencia'],
  [words('instalar|install|desinstalar|uninstall|ejecutar de todos modos|run anyway|ejecutar|run'), 'instalar o ejecutar algo'],
  [words('aceptar y continuar|acepto|i agree|agree|autorizar|authorize|conceder|grant|permitir|allow|firmar|sign'), 'aceptar condiciones o dar permisos'],
  [words('cerrar sesion|log out|logout|sign out|cancelar suscripcion|desactivar|disable|apagar|shut down|reiniciar|restart'), 'cerrar sesión, apagar o desactivar algo'],
];
const CLICKABLE_RISK_MAX = 90; // un párrafo que contiene «enviar» no es un botón de enviar

const TERMINALS = /^(cmd|powershell|pwsh|windowsterminal|wt|conhost|openconsole|regedit|mmc|bash|wsl|mintty|wscript|cscript)\.exe$/;
const MESSAGING = /^(whatsapp(\.root)?|telegram|discord|slack|ms-teams|teams|signal|outlook|olk|thunderbird|skype|messenger|hxoutlook)\.exe$/;
const MESSAGING_TITLE = /(gmail|outlook|whatsapp|telegram|messenger|discord|slack|teams|instagram|linkedin|correo|\bmail\b|chatgpt|claude|gemini)/;
const RUN_DIALOG = /^(ejecutar|run)$/;
const SENSITIVE = words('tarjeta|card number|numero de cuenta|account number|iban|cvv|cvc|pin|dni|passport|pasaporte|seguridad social|ssn|routing number|codigo de verificacion|verification code|otp|contrasena|password|passphrase|api key|clave secreta|clave de acceso|token');
const APPS_CONFIRM = /(terminal|powershell|simbolo del sistema|command prompt|registro|registry|regedit|administrador de tareas|task manager)/;

export const DEFAULT_EXCLUDED = ['keepass.exe', 'keepassxc.exe', '1password.exe', 'bitwarden.exe', 'dashlane.exe', 'lastpass.exe', 'nordpass.exe', 'protonpass.exe'];

/** Teclas del propio Windows: volumen y reproducción. No llegan a ninguna ventana, así que da igual cuál esté delante. */
export const isMedia = (keys) => /^(volume(up|down|mute)|playpause|nexttrack|prevtrack)$/.test(strip(keys).trim());

export function riskyName(names) {
  for (const n of [].concat(names || [])) {
    const s = strip(n).trim();
    if (!s || s.length > CLICKABLE_RISK_MAX) continue;
    for (const [re, why] of RISKY) if (re.test(s)) return why;
  }
  return null;
}

/**
 * @param {object} a acción { do, text, keys, target, url, risk }
 * @param {object} ctx { el:{names,type,password}, win:{title,process,elevated,own}, excluded:[], confirmAll }
 */
export function assess(a, ctx = {}) {
  if (a.do === 'key' && isMedia(a.keys) && !a.risk) return ctx.confirmAll ? { confirm: 'cada acción (modo prudente)' } : null;
  const win = ctx.win || {};
  const el = ctx.el || {};
  const names = [el.name, ...(el.names || [])].filter(Boolean);
  const label = names[0] || '';
  const process = strip(win.process);
  const title = strip(win.title);
  const input = !['wait', 'wait_for', 'open_app', 'open_url', 'focus_window'].includes(a.do);

  if (input) {
    if (win.own) return { block: 'SkyDesk no puede manejar sus propias ventanas.' };
    if ((ctx.excluded || []).includes(process)) return { block: `«${win.process}» está en tu lista de apps excluidas.` };
    if (win.elevated) return { block: 'Esa ventana se ejecuta como administrador y Windows no deja controlarla. Hazlo tú.' };
  }

  const typing = a.do === 'type' || a.do === 'set_text';
  if (typing) {
    if (el.password) return { block: 'Es un campo de contraseña. Escríbela tú.' };
    if (names.some((n) => SENSITIVE.test(strip(n)) && n.length < CLICKABLE_RISK_MAX)) return { block: `«${label}» pide un dato sensible. Escríbelo tú.` };
  }

  const keys = a.do === 'key' ? strip(a.keys).replace(/\s/g, '').replace(/return|intro/, 'enter').replace(/control/, 'ctrl').replace(/supr|del(?!ete)/, 'delete') : '';
  if (input && TERMINALS.test(process) && (typing || a.do === 'key')) return { confirm: 'escribir en una terminal o herramienta del sistema' };
  if (input && RUN_DIALOG.test(title) && (typing || a.do === 'key' || a.do.includes('click'))) return { confirm: 'usar el cuadro Ejecutar de Windows' };
  if (/^(win\+r|win\+x|meta\+r)$/.test(keys)) return { confirm: 'abrir el cuadro Ejecutar de Windows' };

  const messaging = MESSAGING.test(process) || MESSAGING_TITLE.test(title);
  if (messaging && (/(^|\+)enter$/.test(keys) || (a.do === 'type' && /\n/.test(a.text || '')))) return { confirm: 'enviar un mensaje' };
  if (/^ctrl\+enter$/.test(keys)) return { confirm: 'enviar algo' };
  if (/enter$|^space$/.test(keys)) { const why = riskyName(names); if (why) return { confirm: why }; }
  if (keys === 'shift+delete' || (process === 'explorer.exe' && /(^|\+)delete$|^ctrl\+d$/.test(keys))) return { confirm: 'borrar archivos' };

  if (['click', 'double_click'].includes(a.do)) { const why = riskyName(names); if (why) return { confirm: why }; }
  if (a.do === 'drag' && /papelera|recycle bin/.test(strip(ctx.to?.name))) return { confirm: 'borrar archivos' };

  if (a.do === 'open_app' && APPS_CONFIRM.test(strip(a.target))) return { confirm: 'abrir una herramienta del sistema' };
  if (a.do === 'open_url') {
    let u;
    try { u = new URL(a.target); } catch { return { block: 'La dirección no es válida.' }; }
    if (!/^https?:$/.test(u.protocol)) return { block: 'Solo se pueden abrir direcciones http o https.' };
    if (u.username || u.password) return { block: 'La dirección lleva credenciales incrustadas.' };
    // Una página maliciosa podría pedir que se saquen datos dentro de la dirección.
    if ((u.search + u.hash).length > 200) return { confirm: 'abrir una dirección que lleva muchos datos' };
  }
  if (a.risk) return { confirm: String(a.risk).slice(0, 120) };
  if (ctx.confirmAll && a.do !== 'wait' && a.do !== 'scroll' && a.do !== 'hover') return { confirm: 'cada acción (modo prudente)' };
  return null;
}
