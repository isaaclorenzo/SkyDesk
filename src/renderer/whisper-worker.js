// Whisper en local: el audio no sale del PC. Usa la tarjeta gráfica si puede y, si no, el procesador.
import { env, pipeline } from './vendor/transformers.min.js';

env.allowLocalModels = false;
env.backends.onnx.wasm.wasmPaths = new URL('./vendor/', import.meta.url).href;

let asr;
async function load(model) {
  const files = {};
  const progress_callback = (p) => {
    if (p.status !== 'progress' || !p.total) return;
    files[p.file] = p;
    const all = Object.values(files);
    postMessage({ progress: Math.floor((100 * all.reduce((s, f) => s + f.loaded, 0)) / all.reduce((s, f) => s + f.total, 0)) });
  };
  const adapter = await navigator.gpu?.requestAdapter({ powerPreference: 'high-performance' }).catch(() => null);
  let error;
  for (const device of adapter ? ['webgpu', 'wasm'] : ['wasm']) {
    try {
      const dtype = device === 'webgpu' ? { encoder_model: 'q4', decoder_model_merged: 'q4' } : 'q8';
      const p = await pipeline('automatic-speech-recognition', model, { device, dtype, progress_callback });
      await p(new Float32Array(16000), { language: 'es', max_new_tokens: 2 }); // calienta los sombreadores
      postMessage({ ready: true, device });
      return p;
    } catch (e) { error = e; }
  }
  throw error;
}

onmessage = async ({ data }) => {
  if (data.load) {
    asr = load(data.load);
    asr.catch((e) => postMessage({ error: e.message, fatal: true }));
    return;
  }
  try {
    const p = await asr;
    const r = await p(data.pcm, { language: data.language, task: 'transcribe', max_new_tokens: 200 });
    postMessage({ id: data.id, text: r.text });
  } catch (e) { postMessage({ id: data.id, error: e.message }); }
};
