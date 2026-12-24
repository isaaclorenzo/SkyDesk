import test from 'node:test';
import assert from 'node:assert/strict';
import { assess, riskyName, DEFAULT_EXCLUDED } from '../../src/main/agent/safety.js';

const web = { title: 'Tienda - Microsoft Edge', process: 'msedge.exe' };
const btn = (name) => ({ el: { name, type: 'Button' }, win: web });
const kind = (r) => (r ? Object.keys(r)[0] : null);

test('botones peligrosos piden permiso, en español y en inglés', () => {
  for (const n of ['Enviar', 'Send', 'Publicar', 'Eliminar', 'Vaciar papelera', 'Comprar ahora', 'Pagar 12 €', 'Place order', 'Instalar', 'Desinstalar', 'Cerrar sesión', 'I agree', 'Transferir']) {
    assert.equal(kind(assess({ do: 'click' }, btn(n))), 'confirm', n);
  }
});
test('botones normales no piden permiso', () => {
  for (const n of ['Buscar', 'Siguiente', 'Archivo', 'Guardar', 'Aceptar', 'Nueva pestaña', 'Postres', 'Recomendados', 'Bordes', 'Ordenadores']) {
    assert.equal(assess({ do: 'click' }, btn(n)), null, n);
  }
});
test('un texto largo que menciona enviar no es un botón de enviar', () => {
  assert.equal(riskyName('x'.repeat(60) + ' enviar el informe a tiempo es importante'), null);
});
test('nunca escribe contraseñas ni datos bancarios', () => {
  assert.equal(kind(assess({ do: 'type', text: 'x' }, { el: { name: 'Clave', password: true }, win: web })), 'block');
  for (const n of ['Número de tarjeta', 'Card number', 'CVV', 'IBAN', 'Contraseña', 'Código de verificación']) assert.equal(kind(assess({ do: 'set_text', text: 'x' }, btn(n))), 'block', n);
  assert.equal(assess({ do: 'type', text: 'x' }, btn('Palabras clave')), null);
});
test('ventanas excluidas, elevadas y propias quedan bloqueadas', () => {
  assert.equal(kind(assess({ do: 'click' }, { win: { process: 'KeePass.exe' }, excluded: DEFAULT_EXCLUDED })), 'block');
  assert.equal(kind(assess({ do: 'click' }, { win: { process: 'x.exe', elevated: true } })), 'block');
  assert.equal(kind(assess({ do: 'click' }, { win: { process: 'electron.exe', own: true } })), 'block');
});
test('terminales y cuadro Ejecutar', () => {
  assert.equal(kind(assess({ do: 'type', text: 'dir' }, { win: { process: 'WindowsTerminal.exe' } })), 'confirm');
  assert.equal(kind(assess({ do: 'type', text: 'cmd' }, { win: { process: 'explorer.exe', title: 'Ejecutar' } })), 'confirm');
  assert.equal(kind(assess({ do: 'key', keys: 'win+r' }, { win: web })), 'confirm');
  assert.equal(kind(assess({ do: 'open_app', target: 'Símbolo del sistema' }, {})), 'confirm');
});
test('el volumen y la música no dependen de la ventana que haya delante', () => {
  for (const win of [{ process: 'powershell.exe' }, { process: 'x.exe', elevated: true }, { process: 'electron.exe', own: true }]) assert.equal(assess({ do: 'key', keys: 'volumeup' }, { win }), null);
  assert.equal(kind(assess({ do: 'key', keys: 'ctrl+volumeup' }, { win: { process: 'powershell.exe' } })), 'confirm');
  assert.equal(kind(assess({ do: 'key', keys: 'playpause' }, { confirmAll: true })), 'confirm');
});
test('enviar con Intro en mensajería', () => {
  const chat = { win: { process: 'WhatsApp.exe', title: 'WhatsApp' } };
  assert.equal(kind(assess({ do: 'key', keys: 'enter' }, chat)), 'confirm');
  assert.equal(kind(assess({ do: 'type', text: 'hola\n' }, chat)), 'confirm');
  assert.equal(assess({ do: 'type', text: 'hola' }, chat), null);
  assert.equal(kind(assess({ do: 'key', keys: 'ctrl+enter' }, { win: web })), 'confirm');
  assert.equal(kind(assess({ do: 'key', keys: 'enter' }, btn('Eliminar'))), 'confirm');
  assert.equal(assess({ do: 'key', keys: 'enter' }, { win: web }), null);
});
test('borrar archivos con el teclado', () => {
  const ex = { win: { process: 'explorer.exe', title: 'Documentos' } };
  for (const k of ['delete', 'supr', 'shift+del', 'ctrl+d']) assert.equal(kind(assess({ do: 'key', keys: k }, ex)), 'confirm', k);
  assert.equal(kind(assess({ do: 'key', keys: 'shift+delete' }, { win: web })), 'confirm');
});
test('direcciones', () => {
  assert.equal(assess({ do: 'open_url', target: 'https://es.wikipedia.org/wiki/Madrid' }), null);
  for (const u of ['file:///C:/x', 'javascript:alert(1)', 'ms-settings:', 'no es url', 'https://a:b@c.com']) assert.equal(kind(assess({ do: 'open_url', target: u })), 'block', u);
  assert.equal(kind(assess({ do: 'open_url', target: `https://x.com/?d=${'a'.repeat(300)}` })), 'confirm');
});
test('risk declarado por el modelo y modo prudente', () => {
  assert.deepEqual(assess({ do: 'click', risk: 'reserva la mesa' }, { win: web }), { confirm: 'reserva la mesa' });
  assert.equal(kind(assess({ do: 'click' }, { ...btn('Buscar'), confirmAll: true })), 'confirm');
});
