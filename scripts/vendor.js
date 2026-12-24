// Copia a vendor/ solo los archivos de la librería de voz que usa la interfaz.
import fs from 'node:fs';
import path from 'node:path';

const out = path.join(import.meta.dirname, '..', 'vendor');
const nm = path.join(import.meta.dirname, '..', 'node_modules');
fs.mkdirSync(out, { recursive: true });
for (const f of ['@huggingface/transformers/dist/transformers.min.js', 'onnxruntime-web/dist/ort-wasm-simd-threaded.asyncify.mjs', 'onnxruntime-web/dist/ort-wasm-simd-threaded.asyncify.wasm']) {
  fs.copyFileSync(path.join(nm, f), path.join(out, path.basename(f)));
}
