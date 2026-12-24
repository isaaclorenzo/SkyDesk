// Actuar mientras el modelo aún escribe: cada acción se ejecuta en cuanto llega completa, sin esperar al resto del lote.
// Una acción solo cuenta cuando se cierra su llave, así que su campo risk ya está y las reglas de seguridad se aplican igual.

/** Saca de un JSON a medio escribir los objetos ya completos de la lista «actions» del primer nivel. */
export class ActionReader {
  constructor() { this.buf = ''; this.i = 0; this.stack = []; this.str = -1; this.key = ''; this.start = -1; }

  push(delta) {
    this.buf += delta;
    const out = [];
    const { buf, stack } = this;
    for (; this.i < buf.length; this.i++) {
      const c = buf[this.i];
      if (this.str >= 0) {
        if (c === '\\') { if (this.i + 1 >= buf.length) break; this.i++; } else if (c === '"') {
          if (stack.length === 1) this.key = buf.slice(this.str + 1, this.i);
          this.str = -1;
        }
        continue;
      }
      if (c === '"') this.str = this.i;
      else if (c === '{' || c === '[') {
        if (c === '{' && stack.length === 2 && stack[1] === 'actions') this.start = this.i;
        stack.push(c === '[' && stack.length === 1 && this.key === 'actions' ? 'actions' : c);
      } else if (c === '}' || c === ']') {
        stack.pop();
        if (stack.length === 2 && stack[1] === 'actions' && this.start >= 0) {
          out.push(JSON.parse(buf.slice(this.start, this.i + 1)));
          this.start = -1;
        }
      }
    }
    return out;
  }
}

/** Cola de acciones que se va llenando. next() da la siguiente, o null cuando ya no habrá más. */
export class Feed {
  constructor() { this.items = []; this.taken = 0; this.args = null; this.reader = new ActionReader(); }

  push(delta) {
    if (this.closed || this.broken) return;
    // Ante cualquier rareza se deja de adelantar trabajo: el lote completo llega después igualmente.
    try { this.items.push(...this.reader.push(delta)); } catch { this.broken = true; }
    this.wake?.();
  }

  /** Si esta llamada es la que se estaba adelantando. Se compara solo qué se hace: el programa intermedio puede retocar los datos. */
  matches(args) { return this.items.slice(0, this.taken).every((a, i) => a.do === args?.actions?.[i]?.do); }

  /** Ha llegado la llamada entera (args), o el turno se ha cortado (sin args). */
  close(args) {
    if (this.closed) return;
    this.closed = true;
    this.args = args || null;
    if (Array.isArray(args?.actions)) this.items = args.actions;
    else this.items.length = Math.min(this.items.length, this.taken); // lo que no ha empezado ya no se hace
    this.wake?.();
  }

  async next() {
    while (this.taken >= this.items.length && !this.closed) await new Promise((ok) => { this.wake = ok; });
    return this.taken < this.items.length ? this.items[this.taken++] : null;
  }
}
