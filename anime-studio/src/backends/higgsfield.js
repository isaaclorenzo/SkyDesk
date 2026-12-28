// Higgsfield: la sesión la tiene su conector MCP, no este programa. Aquí se preparan las peticiones exactas
// para generate_video_batch y generate_image_batch, y luego se apuntan los resultados.
export const id = 'higgsfield', key = null, paid = true, relay = true;
const USE = { personaje: 'characters', redibujo: 'characters', lugar: 'places', objeto: 'other', hoja: 'characters', clave: 'film_story' };

/** state.images[ref].id es el identificador de la imagen dentro de Higgsfield (subida o generada allí). */
export function videoRequests(takes, state, folder) {
  const missing = new Set(), index = {};
  const requests = takes.map((t, i) => {
    index[i] = t.id;
    const medias = t.medias.map((m) => { const v = state.images?.[m.ref]?.id; if (!v) missing.add(m.ref); return { role: m.role, value: v || `FALTA:${m.ref}` }; });
    return { index: i, params: { model: t.model, prompt: t.prompt, ...(medias.length ? { medias } : {}), ...t.params, ...(folder ? { folder_id: folder } : {}) } };
  });
  return { tool: 'generate_video_batch', requests, index, missing: [...missing] };
}
export function imageRequests(pictures, state, folder, model = 'auto') {
  const missing = new Set(), index = {};
  const requests = pictures.map((p, i) => {
    index[i] = p.id;
    const medias = p.refs.map((r) => { const v = state.images?.[r]?.id; if (!v) missing.add(r); return { role: 'image', value: v || `FALTA:${r}` }; });
    return { index: i, params: { model, prompt: p.prompt, aspect_ratio: p.aspect, use_case: USE[p.kind] || 'illustration', ...(medias.length ? { medias } : {}), ...(folder ? { folder_id: folder } : {}) } };
  });
  return { tool: 'generate_image_batch', requests, index, missing: [...missing] };
}
