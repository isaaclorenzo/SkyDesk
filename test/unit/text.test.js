import test from 'node:test';
import assert from 'node:assert/strict';
import { renderTree, toRow } from '../../src/main/desktop/tree.js';
import { findApp } from '../../src/main/desktop/desktop.js';
import { parseKeys } from '../../src/main/desktop/win32.js';
import { clean, isStop, wav } from '../../src/renderer/voice.js';

const id = (x, y) => ({ x, y });
test('el árbol oculta contraseñas y quita caracteres invisibles', () => {
  const rows = [[1, 'Edit', 'Clave', 'secreto', 0, 0, 10, 10, 1 | 2 | 8, ''], [2, 'Button', 'Gu\u202eardar\u200b', '', 0, 0, 10, 10, 1 | 4, ''], [3, 'Button', 'No', '', 0, 0, 10, 10, 4, '']].map(toRow);
  const { text, actionable } = renderTree(rows, id);
  assert.ok(!text.includes('secreto'));
  assert.match(text, /\[1\] edit "Clave" \(contraseña\)/);
  assert.match(text, /\[2\] btn "Gu ardar"/);
  assert.match(text, /\[3\] btn "No" desactivado/);
  assert.equal(actionable, 3);
});
test('buscar apps del menú Inicio', () => {
  const apps = ['Desinstalar Chrome', 'Google Chrome', 'Bloc de notas', 'Word', 'WordPad', 'Configuración'].map((Name) => ({ Name, AppID: Name }));
  assert.equal(findApp(apps, 'chrome').Name, 'Google Chrome');
  assert.equal(findApp(apps, 'notepad').Name, 'Bloc de notas');
  assert.equal(findApp(apps, 'word').Name, 'Word');
  assert.equal(findApp(apps, 'configuracion').Name, 'Configuración');
  assert.equal(findApp(apps, 'photoshop'), null);
});
test('combinaciones de teclas', () => {
  assert.deepEqual(parseKeys('Control + Shift + S'), ['ctrl', 'shift', 's']);
  assert.deepEqual(parseKeys('ctrl++'), ['ctrl', 'plus']);
  assert.deepEqual(parseKeys('Intro'), ['enter']);
  assert.throws(() => parseKeys('ctrl+inventada'));
});
test('órdenes de parar', () => {
  for (const t of ['Para', '¡Para!', 'Detente.', 'para, para', 'Stop']) assert.ok(isStop(t), t);
  for (const t of ['para mañana', 'cancela la reunión', 'alto contraste']) assert.ok(!isStop(t), t);
});
test('limpieza de la transcripción', () => {
  assert.equal(clean(' [Música] '), '');
  assert.equal(clean('Gracias.'), '');
  assert.equal(clean('Gracias, abre el correo'), 'Gracias, abre el correo');
  assert.equal(wav(new Float32Array(10)).length, 64);
});
