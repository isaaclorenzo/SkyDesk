// Utilidades para las API con respuesta en streaming (SSE).
export async function* sse(res) {
  const dec = new TextDecoder();
  let buf = '';
  for await (const c of res.body) {
    buf += dec.decode(c, { stream: true });
    const parts = buf.split(/\r?\n\r?\n/);
    buf = parts.pop();
    for (const p of parts) {
      const d = p.split(/\r?\n/).filter((l) => l.startsWith('data:')).map((l) => l.slice(5).trim()).join('\n');
      if (d && d !== '[DONE]') yield JSON.parse(d);
    }
  }
  const d = buf.trim();
  if (d.startsWith('data:') && !d.includes('[DONE]')) yield JSON.parse(d.slice(5));
}

export async function request(url, { signal, headers, body, method = body ? 'POST' : 'GET', retries = 2 }, name) {
  for (let i = 0; ; i++) {
    const r = await fetch(url, { method, signal, headers: { 'Content-Type': 'application/json', ...headers }, body: body && JSON.stringify(body) });
    if (r.ok) return r;
    const t = await r.text();
    let msg = t.slice(0, 300);
    try { const j = JSON.parse(t); msg = ([].concat(j)[0].error?.message || j.message || msg).slice(0, 400); } catch { /* texto */ }
    if ((r.status === 503 || r.status === 500) && i < retries) { await new Promise((k) => setTimeout(k, 500 * (i + 1))); continue; }
    if (r.status === 503) msg = `ese modelo está saturado ahora mismo. Prueba en un momento o elige otro en Ajustes. (${msg})`;
    if (r.status === 429) msg = `has llegado al límite de uso del plan. Espera un poco o cambia de modelo. (${msg})`;
    if (r.status === 401 || r.status === 403) msg = `la clave no es válida o no tiene acceso. (${msg})`;
    throw Object.assign(new Error(`${name}: ${msg}`), { status: r.status });
  }
}

/** Quita imágenes antiguas del historial: solo importan las últimas. */
export const KEEP_IMAGES = 2;
