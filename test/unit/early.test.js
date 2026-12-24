import test from 'node:test';
import assert from 'node:assert/strict';
import { ActionReader, Feed } from '../../src/main/agent/early.js';
import { findApp } from '../../src/main/agent/apps.js';
import { reflex, routine, teach } from '../../src/main/agent/reflex.js';
import { Session } from '../../src/main/agent/session.js';

const ARGS = { note: 'a "comillas" ] }', actions: [{ do: 'type', text: 'llaves } ] " \\ y {"actions":[{}]}' }, { do: 'click', id: 2, extra: { a: [1, { b: 2 }] } }], final: 'Listo {"x"}' };
test('acciones de un JSON a medias: salen todas, una vez y enteras, se corte donde se corte', () => {
  const json = JSON.stringify(ARGS);
  for (const size of [1, 2, 3, 7, 1000]) {
    const r = new ActionReader();
    const out = [];
    for (let i = 0; i < json.length; i += size) out.push(...r.push(json.slice(i, i + size)));
    assert.deepEqual(out, ARGS.actions, `trozos de ${size}`);
  }
  const r = new ActionReader();
  assert.deepEqual(r.push('{"actions":[{"do":"click","id":1'), []); // sin cerrar no cuenta: puede faltar risk
  assert.equal(r.push('}').length, 1);
});
test('la cola espera a que lleguen acciones; al cortar no empieza ninguna más', async () => {
  const f = new Feed();
  f.push('{"actions":[{"do":"a"},');
  assert.equal((await f.next()).do, 'a');
  const wait = f.next();
  f.push('{"do":"b"},{"do":"c"}');
  assert.equal((await wait).do, 'b');
  f.close();
  assert.equal(await f.next(), null);
  const g = new Feed();
  g.push('{"actions":[{"do":"a"}');
  await g.next();
  g.close({ actions: [{ do: 'a' }, { do: 'z' }] }); // el resto sale de la llamada entera
  assert.equal((await g.next()).do, 'z');
  assert.equal(await g.next(), null);
});

const make = (run, act) => {
  const events = [];
  const desktop = { observe: async () => ({ text: '<pantalla></pantalla>' }), takeContext: () => '', watch() {}, act, apps: async () => [{ Name: 'Calculadora', AppID: 'c' }] };
  const texts = [];
  const provider = { run: async (q, h) => { texts.push(q.text); await run(h); } };
  return { events, texts, s: new Session({ desktop, emit: (e) => events.push(e), settings: () => ({ provider: 'x', providers: { x: {} }, custom: '', memory: [] }), createProvider: async () => provider }) };
};
const tick = () => new Promise((r) => setTimeout(r, 5));
test('se actúa mientras el modelo escribe, y el lote no se repite al llegar entero', async () => {
  const did = [];
  let acts = 0;
  const m = make(async (h) => {
    h.onAct(1, '{"actions":[{"do":"uno"},');
    await tick();
    assert.deepEqual(did, ['uno']); // ya ha empezado
    h.onAct(1, '{"do":"dos"}]}');
    const r = await h.callTool('act', { actions: [{ do: 'uno' }, { do: 'dos' }] });
    assert.equal(r.text, 'hecho');
  }, async (_a, _s, feed) => { acts++; for (let a; (a = await feed.next());) did.push(a.do); return { text: 'hecho' }; });
  await m.s.submit('uno');
  assert.deepEqual([acts, did], [1, ['uno', 'dos']]);
  assert.equal(m.events.at(-1).state, 'idle');
});
test('una llamada mal escrita no se mezcla con la siguiente', async () => {
  const did = [];
  const act = async (args, _s, feed) => { for (const a of feed ? [] : args.actions) did.push(a.do); for (let a; feed && (a = await feed.next());) { did.push(a.do); await tick(); } return { text: 'ok' }; };
  let m = make(async (h) => { // la segunda también se adelanta
    h.onAct(1, '{"actions":[{"do":"uno"},{"do":');
    await tick();
    h.onAct(2, '{"actions":[{"do":"dos"},');
    await h.callTool('act', { actions: [{ do: 'dos' }, { do: 'tres' }] });
  }, act);
  await m.s.submit('x');
  assert.deepEqual(did.splice(0), ['uno', 'dos', 'tres']);
  m = make(async (h) => { // la segunda llega entera, sin avisar antes
    h.onAct(1, '{"actions":[{"do":"uno"},{"do":');
    await tick();
    await h.callTool('act', { actions: [{ do: 'dos' }, { do: 'tres' }] });
  }, act);
  await m.s.submit('x');
  assert.deepEqual(did, ['uno', 'dos', 'tres']);
  assert.equal(m.s.inTool, 0);
});
test('si el turno acaba sin la llamada entera, lo adelantado se cierra y no queda nada colgado', async () => {
  const did = [];
  const m = make(async (h) => { h.onAct(1, '{"actions":[{"do":"uno"},{"do":'); await tick(); }, async (_a, _s, feed) => { for (let a; (a = await feed.next());) did.push(a.do); return { text: '' }; });
  await m.s.submit('uno');
  assert.deepEqual(did, ['uno']);
  assert.equal(m.s.running, false);
});

const apps = async () => ['Calculadora', 'Bloc de notas', 'Google Chrome', 'Spotify'].map((Name) => ({ Name, AppID: Name }));
test('reflejos: solo lo inequívoco se cumple sin preguntar al modelo', async () => {
  const first = async (t) => (await reflex(t, apps))?.actions[0];
  assert.deepEqual(await first('Abre la calculadora, por favor.'), { do: 'open_app', target: 'Calculadora' });
  assert.deepEqual(await first('SkyDesk, abre el bloc de notas'), { do: 'open_app', target: 'Bloc de notas' });
  assert.equal((await first('abre spotify')).do, 'open_app'); // instalada antes que la web
  assert.deepEqual(await first('abre youtube'), { do: 'open_url', target: 'https://www.youtube.com/' });
  assert.equal((await first('busca gatos & perros en YouTube')).target, 'https://www.youtube.com/results?search_query=gatos%20%26%20perros');
  assert.deepEqual(await first('sube el volumen'), { do: 'key', keys: 'volumeup' });
  assert.deepEqual((await reflex('silencia', apps)).actions.map((a) => a.keys), ['volumeup', 'volumedown', 'volumemute']);
  assert.ok(!(await reflex('activa el sonido', apps)).actions.some((a) => a.keys === 'volumemute'));
  for (const t of ['abre el correo de Ana', 'abre informe.docx', 'abre photoshop', 'abre constructor', 'baja el archivo adjunto', 'busca la factura en el correo', 'busca vuelos en google y reserva el más barato', 'sube la foto', '¿qué ves?', '']) assert.equal(await reflex(t, apps), null, t);
});
test('reflejos: carpetas, atajos y la hora', async () => {
  const first = async (t) => (await reflex(t, apps))?.actions[0];
  assert.deepEqual(await first('abre mis descargas') ?? await first('abre la carpeta de descargas'), { do: 'open_app', target: 'descargas' });
  assert.deepEqual(await first('Copia esto'), { do: 'key', keys: 'ctrl+c' });
  assert.deepEqual(await first('ponla a la izquierda'), { do: 'key', keys: 'win+left' });
  const clock = await reflex('¿Qué hora es?', apps);
  assert.deepEqual(clock.actions, []);
  assert.match(clock.final, /^Son las \d{1,2}:\d{2}/);
  for (const t of ['copia el informe', 'cierra la sesión', 'pega la foto en el correo', 'recarga el móvil']) assert.equal(await reflex(t, apps), null, t);
});
test('apps por su nombre de menú, en inglés o por el del programa', () => {
  const list = ['Microsoft Edge', 'Google Chrome', 'Bloc de notas', 'Word', 'Fotos', 'Administrador de tareas', 'Paint', 'Google Drive'].map((Name) => ({ Name, AppID: Name }));
  const find = (q) => findApp(list, q)?.Name;
  assert.deepEqual(['msedge', 'chrome.exe', 'notepad', 'winword', 'Microsoft Word', 'Photos', 'task manager', 'mspaint', 'Google Drive'].map(find), ['Microsoft Edge', 'Google Chrome', 'Bloc de notas', 'Word', 'Word', 'Fotos', 'Administrador de tareas', 'Paint', 'Google Drive']);
  for (const q of ['constructor', 'Microsoft Access', '__proto__']) assert.equal(find(q), undefined, q);
});
test('el navegador es el que tenga el usuario, y buscar ya lo abre', async () => {
  assert.deepEqual((await reflex('abre el navegador', apps)).actions, [{ do: 'open_app', target: 'navegador' }]);
  assert.deepEqual((await reflex('Abre el navegador y busca vuelos baratos a Lisboa', apps)).actions, [{ do: 'open_url', target: 'https://www.google.com/search?q=vuelos%20baratos%20a%20Lisboa' }]);
});
test('reflejos: varias órdenes seguidas, todas o ninguna, salvo abrir', async () => {
  const names = async (t) => (await reflex(t, apps))?.actions.map((a) => a.target || a.keys);
  assert.deepEqual([...new Set(await names('Abre Spotify y sube el volumen'))], ['Spotify', 'volumeup']);
  assert.deepEqual(await names('abre la calculadora, el bloc de notas y spotify'), ['Calculadora', 'Bloc de notas', 'Spotify']);
  assert.deepEqual(await names('abre youtube y busca gatos'), ['https://www.youtube.com/results?search_query=gatos']);
  const r = await reflex('abre la calculadora y suma 2 y 2', apps);
  assert.deepEqual([r.actions.map((a) => a.target), r.partial, r.final], [['Calculadora'], 'abrir Calculadora', undefined]);
  // Lo que se desdice, lo que cambia cómo se abre o lo que depende de lo seleccionado no se adelanta.
  for (const t of ['abre la calculadora y no toques nada', 'abre youtube, mejor spotify', 'abre youtube y ponlo en chrome', 'abre el bloc de notas y copia esto', 'sube el volumen y escribe a Ana', 'escribe hola y sube el volumen']) assert.equal(await reflex(t, apps), null, t);
});
test('rutinas: se enseñan hablando y se inician por su nombre', () => {
  const list = ['Modo trabajo = abre Outlook; baja el volumen', 'vacía ='];
  for (const t of ['modo trabajo', 'Pon el modo trabajo.', 'SkyDesk, activa modo trabajo']) assert.equal(routine(t, list), 'abre Outlook; baja el volumen', t);
  for (const t of ['no pongas el modo trabajo', 'vacía', 'trabajo']) assert.equal(routine(t, list), null, t);
  assert.deepEqual(teach('Cuando diga «modo cine», cierra la ventana y sube el volumen'), { name: 'modo cine', steps: 'cierra la ventana y sube el volumen' });
  assert.equal(teach('cuando puedas, abre el correo'), null);
});
test('si solo se entiende el principio, se abre ya y el modelo sigue desde ahí', async () => {
  const did = [];
  const m = make(async () => {}, async (a) => { did.push(a.actions[0].target); return { text: 'ok', done: true }; });
  await m.s.submit('abre la calculadora y suma 2 y 2');
  assert.deepEqual(did, ['Calculadora']);
  assert.match(m.texts[0], />> abre la calculadora y suma 2 y 2\n\(SkyDesk ya ha hecho el principio: abrir Calculadora/);
});
test('lo resuelto por reflejo se le cuenta al modelo en la siguiente petición, una sola vez', async () => {
  const m = make(async () => {}, async () => ({ text: 'ok', done: true }));
  await m.s.submit('abre la calculadora');
  assert.equal(m.texts.length, 0);
  assert.equal(m.events.find((e) => e.type === 'text').delta, 'Aquí tienes Calculadora.');
  await m.s.submit('¿qué ves?');
  await m.s.submit('¿y ahora?');
  assert.match(m.texts[0], /pidió «abre la calculadora» y ya está hecho/);
  assert.doesNotMatch(m.texts[1], /ya está hecho/);
});
