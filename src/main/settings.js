import fs from 'node:fs';
import path from 'node:path';
import { safeStorage } from 'electron';
import { DEFAULT_EXCLUDED } from './agent/safety.js';

export const DEFAULTS = {
  provider: '',
  providers: {
    codex: { model: 'gpt-6.1-terra', effort: 'low', fast: false },
    claude: { model: 'claude-haiku-5-5' },
    gemini: { model: 'gemini-3.8-flash' },
    opencode: { model: 'opencode/mimo-v2.6-flash-free' },
    openai: { baseUrl: 'http://localhost:11434/v1', model: '' },
  },
  shortcut: 'Control+Alt+Space',
  tempo: 'fast', // fast: el modelo piensa lo mínimo. custom: lo que diga cada proveedor
  speed: 'balanced',
  confirmAll: false,
  autoScreenshot: true,
  excluded: DEFAULT_EXCLUDED,
  custom: '',
  memory: [],
  speak: true,
  autostart: false,
  stt: 'local',
  sttModel: 'onnx-community/whisper-small',
  language: 'es',
  voiceMode: 'turns',
  liveModel: 'gemini-live-1',
  captionText: '#ffffff',
  captionBack: '#101a2c',
  captionSize: 'normal',
};
const SECRETS = ['gemini', 'openai'];

export class Settings {
  constructor(dir) {
    this.file = path.join(dir, 'settings.json');
    this.secretFile = path.join(dir, 'secrets.json');
    let saved = {};
    try { saved = JSON.parse(fs.readFileSync(this.file, 'utf8')); } catch { /* primera vez */ }
    this.data = { ...DEFAULTS, ...saved, providers: Object.fromEntries(Object.entries(DEFAULTS.providers).map(([k, v]) => [k, { ...v, ...saved.providers?.[k] }])) };
    this.secrets = {};
    try { this.secrets = JSON.parse(fs.readFileSync(this.secretFile, 'utf8')); } catch { /* sin claves */ }
  }

  write(file, data) {
    fs.writeFileSync(`${file}.tmp`, JSON.stringify(data, null, 2));
    fs.renameSync(`${file}.tmp`, file);
  }

  update(patch) {
    const d = this.data;
    for (const [k, v] of Object.entries(patch)) {
      if (!(k in DEFAULTS)) continue;
      if (k === 'providers') { for (const [id, c] of Object.entries(v)) if (d.providers[id]) d.providers[id] = { ...d.providers[id], ...c }; }
      else if (Array.isArray(DEFAULTS[k])) d[k] = [].concat(v).map((x) => String(x).trim()).filter(Boolean).slice(0, 200);
      else if (typeof v === typeof DEFAULTS[k]) d[k] = v;
    }
    d.excluded = d.excluded.map((x) => x.toLowerCase());
    this.write(this.file, d);
    return d;
  }

  hasSecret(id) { return !!this.secrets[id]; }

  async setSecret(id, value) {
    if (!SECRETS.includes(id)) throw new Error('Clave desconocida');
    if (!value) delete this.secrets[id];
    else {
      if (!(await safeStorage.isAsyncEncryptionAvailable())) throw new Error('Windows no ofrece cifrado en esta sesión');
      this.secrets[id] = (await safeStorage.encryptStringAsync(String(value).trim())).toString('base64');
    }
    this.write(this.secretFile, this.secrets);
  }

  async secret(id) {
    if (!this.secrets[id]) return '';
    const r = await safeStorage.decryptStringAsync(Buffer.from(this.secrets[id], 'base64'));
    return typeof r === 'string' ? r : r.result;
  }
}
