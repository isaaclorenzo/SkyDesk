import test from 'node:test';
import assert from 'node:assert/strict';
import { brief, COMMANDS, suggest } from '../../src/renderer/suggest.js';
import { reflex } from '../../src/main/agent/reflex.js';

const from = { past: ['manda el correo a Ana', 'sube la foto'], routines: ['Modo trabajo = abre Outlook'], apps: ['Desinstalar Spotify', 'Spotify Widget', 'Spotify', 'Cámara'] };

test('completa rutinas, lo ya pedido y las órdenes instantáneas', () => {
  assert.equal(suggest('modo', from), ' trabajo');
  assert.equal(suggest('manda el', from), ' correo a Ana');
  assert.equal(suggest('sube el', from), ' volumen');
  assert.equal(suggest('sube', from), ' la foto'); // lo tuyo, antes que lo de serie
  assert.equal(suggest('que h', from), 'ora es'); // sin tildes también
});
test('completa apps, también en una orden encadenada, y nunca un desinstalador', () => {
  assert.equal(suggest('abre spo', from), 'tify');
  assert.equal(suggest('abre cam', from), 'ara');
  assert.equal(suggest('sube el volumen y abre sp', from), 'otify');
  assert.equal(suggest('abre des', from), '');
});
test('no molesta si no sabe', () => { for (const t of ['', 'a', 'xyz', 'abre s', 'modo trabajo', 'una\nsube el']) assert.equal(suggest(t, from), '', t); });
test('todo lo que propone de serie se cumple sin modelo', async () => { for (const c of COMMANDS) assert.ok((await reflex(c, async () => []))?.final, c); });
test('recorta por palabras enteras', () => {
  assert.equal(brief('abre el bloc de notas y escribe la lista'), 'abre el bloc de notas y escribe…');
  assert.equal(brief('corto'), 'corto');
});
