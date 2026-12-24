import test from 'node:test';
import assert from 'node:assert/strict';
import { matchName } from '../../src/main/desktop/match.js';

const row = (id, type, name, flags = 5, box = [id * 100, 0, 50, 20]) => ({ id, type, name, flags, x: box[0], y: box[1], w: box[2], h: box[3] });
const rows = [row(1, 'Button', 'Guardar'), row(2, 'Button', 'Guardar como…'), row(3, 'Edit', 'Nombre:', 9), row(4, 'Text', 'Nombre', 1), row(5, 'Edit', 'Solo lectura', 1033), row(6, 'MenuItem', 'Imprimir\tCtrl+P'), row(7, 'Button', 'Borrar', 4), row(8, 'Button', 'Borrar')];
const id = (q, typing) => matchName(rows, q, typing).row?.id;

test('encuentra por el nombre visible, sin tildes ni puntos', () => {
  assert.equal(id('guardar'), 1);
  assert.equal(id('Save as|Guardar como'), 2);
  assert.equal(id('Imprimir'), 6);
});
test('para escribir, solo campos en los que se puede', () => {
  assert.equal(id('Nombre', true), 3);
  assert.equal(id('Guardar', true), undefined);
  assert.equal(id('Solo lectura', true), undefined);
});
test('prefiere lo que está activado; si aún hay duda, no elige', () => {
  assert.equal(id('Borrar'), 8);
  const twice = [row(1, 'Button', 'Abrir'), row(2, 'Button', 'Abrir')];
  assert.deepEqual(matchName(twice, 'Abrir').many.map((r) => r.id), [1, 2]);
});
test('un botón y su texto de dentro son lo mismo', () => {
  const nested = [row(1, 'ListItem', 'Red', 65, [0, 0, 200, 40]), row(2, 'Button', 'Red', 5, [10, 10, 50, 20])];
  assert.equal(matchName(nested, 'red').row.id, 2);
});
test('lo que no está, no está', () => { for (const q of ['', 'x', 'Guard', '|', 'no existe']) assert.deepEqual(matchName(rows, q), {}); });
