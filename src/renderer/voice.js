// Micrófono → detección de voz → transcripción, y lectura en voz alta con las voces de Windows.
// En directo no se transcribe aquí: el sonido va y viene tal cual.
const RATE = 16000;
const FRAME = 512; // 32 ms

function join(frames) {
  const pcm = new Float32Array(frames.length * FRAME);
  frames.forEach((f, i) => pcm.set(f, i * FRAME));
  return pcm;
}

export class Voice {
  constructor(o) {
    Object.assign(this, o);
    this.listening = false;
    this.holding = false;
    this.floor = 0.004;
    this.queue = Promise.resolve();
    this.playing = new Set();
  }

  configure(s) {
    if (s.sttModel !== this.settings.sttModel) { this.worker?.terminate(); this.worker = null; }
    if (s.stt !== this.settings.stt) this.offline = false;
    this.settings = s;
    if (!s.speak) { this.quiet(); this.hush(); }
  }

  // ---------- En directo ----------
  async live(on) {
    this.streaming = on;
    this.pending = null;
    if (!on) { this.hush(); this.close(); return; }
    this.quiet();
    if (this.listening) { this.listening = false; this.onListening(false); }
    try {
      await this.open();
      if (!this.streaming) this.close();
    } catch (e) { this.fail(e); sky.invoke('stop'); }
  }

  /** Reproduce la voz que llega a trozos, uno detrás de otro. */
  play(data, rate) {
    if (!this.settings.speak) return;
    const raw = Uint8Array.from(atob(data), (c) => c.charCodeAt(0));
    const pcm = new Int16Array(raw.buffer, 0, raw.length >> 1);
    if (!pcm.length) return;
    this.out ||= new AudioContext();
    const b = this.out.createBuffer(1, pcm.length, rate);
    b.getChannelData(0).set(Float32Array.from(pcm, (v) => v / 32768));
    const s = this.out.createBufferSource();
    s.buffer = b;
    s.connect(this.out.destination);
    this.at = Math.max(this.at || 0, this.out.currentTime + 0.05);
    s.start(this.at);
    this.at += b.duration;
    this.playing.add(s);
    s.onended = () => this.playing.delete(s);
  }

  hush() {
    for (const s of this.playing) s.stop();
    this.playing.clear();
    this.at = 0;
  }

  // ---------- Escuchar ----------
  async open() {
    if (this.ctx) return;
    this.stream = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: true, noiseSuppression: true, autoGainControl: true, channelCount: 1 } });
    this.ctx = new AudioContext({ sampleRate: RATE });
    await this.ctx.audioWorklet.addModule('mic-worklet.js');
    const node = new AudioWorkletNode(this.ctx, 'mic', { numberOfOutputs: 0 });
    node.port.onmessage = (e) => this.frame(e.data);
    this.ctx.createMediaStreamSource(this.stream).connect(node);
  }

  close() {
    this.stream?.getTracks().forEach((t) => t.stop());
    this.ctx?.close();
    this.ctx = this.stream = null;
    this.clip = null;
    this.pre = [];
    this.onLevel(0);
  }

  async listen(on) {
    if (on === this.listening) return;
    this.listening = on;
    this.onListening(on);
    try {
      if (on) { await this.open(); this.warm(); if (!this.listening && !this.holding) this.close(); } else if (!this.holding) this.close();
    } catch (e) { this.fail(e); }
  }

  async hold() {
    this.holding = true;
    this.quiet();
    this.onListening(true);
    this.onStatus('Te escucho…');
    try {
      await this.open();
      this.warm();
      this.clip = [];
      if (!this.holding && !this.listening) this.close();
    } catch (e) { this.fail(e); }
  }

  release() {
    if (!this.holding) return;
    this.holding = false;
    const clip = this.clip;
    this.clip = null;
    this.onStatus('');
    if (!this.listening) { this.onListening(false); setTimeout(() => { if (!this.listening && !this.holding) this.close(); }, 0); }
    if (clip?.length > 8) this.recognize(clip);
  }

  fail(e) {
    this.listening = this.holding = this.streaming = false;
    this.onListening(false);
    this.close();
    this.onStatus('');
    this.onError(e.name === 'NotAllowedError' ? 'Windows no deja usar el micrófono. Actívalo en Configuración > Privacidad y seguridad > Micrófono.' : e.name === 'NotFoundError' ? 'No encuentro ningún micrófono.' : `Micrófono: ${e.message}`);
  }

  frame(f) {
    let sum = 0;
    for (const v of f) sum += v * v;
    const rms = Math.sqrt(sum / f.length);
    this.onLevel(Math.min(1, rms * 9));
    if (this.streaming) {
      if (!this.pending) { this.pending = f; return; }
      const pcm = Int16Array.from([...this.pending, ...f], (v) => Math.max(-1, Math.min(1, v)) * 32767);
      this.pending = null;
      this.onFrame(new Uint8Array(pcm.buffer));
      return;
    }
    if (this.holding) { if (this.clip?.length < 60 * RATE / FRAME) this.clip.push(f); return; }
    if (!this.listening || speechSynthesis.speaking) { this.clip = null; this.pre = []; return; }
    // El umbral sigue al ruido de fondo de la habitación.
    const loud = rms > Math.max(0.011, this.floor * 3.2);
    if (!loud) this.floor = Math.min(0.03, this.floor * 0.97 + rms * 0.03);
    if (!this.clip) {
      this.pre = [...(this.pre || []), f].slice(-10);
      this.hits = loud ? (this.hits || 0) + 1 : 0;
      if (this.hits >= 3) { this.clip = this.pre; this.voiced = 3; this.silent = 0; this.pre = []; this.hits = 0; }
      return;
    }
    this.clip.push(f);
    if (loud) { this.voiced++; this.silent = 0; this.guess = null; } else this.silent++;
    // A media pausa ya se empieza a transcribir: si al final has terminado, el texto está casi listo; si sigues, se descarta.
    if (this.silent === 6 && this.voiced >= 7 && !this.guessing && this.settings.stt === 'local' && this.device) {
      this.guessing = true;
      this.guess = this.transcribe(join(this.clip)).finally(() => { this.guessing = false; });
      this.guess.catch(() => {});
    }
    if (this.silent > 15 || this.clip.length > 30 * RATE / FRAME) {
      const { clip, voiced, guess } = this;
      this.clip = this.guess = null;
      if (voiced >= 7) this.recognize(clip, guess);
    }
  }

  // ---------- Transcribir ----------
  recognize(frames, guess) {
    this.queue = this.queue.then(async () => {
      this.onStatus('Transcribiendo…');
      try {
        const t = clean(await (guess?.catch(() => this.transcribe(join(frames))) || this.transcribe(join(frames))));
        this.onStatus('');
        if (t) this.onText(t);
      } catch (e) { this.onStatus(''); this.onError(`No pude transcribir: ${e.message}`); }
    });
    return this.queue;
  }

  async transcribe(pcm) {
    if (this.settings.stt === 'gemini' && !this.offline) {
      try { return await sky.invoke('transcribe', wav(pcm)); } catch (e) {
        if (!/saturado|límite|fetch|timeout|aborted/i.test(e.message)) throw e;
        this.offline = true; // Google no puede ahora: se sigue en este PC hasta reiniciar o cambiar los ajustes
        this.onNotice('Google no puede transcribir ahora. Lo hago en este PC; la primera vez hay que descargar el modelo de voz.');
      }
    }
    this.warm(true);
    return new Promise((resolve, reject) => {
      const id = (this.n = (this.n || 0) + 1);
      this.jobs.set(id, { resolve, reject });
      this.worker.postMessage({ id, pcm, language: this.settings.language }, [pcm.buffer]);
    });
  }

  warm(force) {
    if ((this.settings.stt !== 'local' && !force) || this.worker) return;
    this.jobs = new Map();
    this.worker = new Worker('whisper-worker.js', { type: 'module' });
    this.worker.onmessage = ({ data: m }) => {
      if (m.progress != null) { this.onStatus(m.progress < 100 ? `Descargando la voz local, solo esta vez: ${m.progress} %` : 'Preparando la voz local…'); return; }
      if (m.ready) { this.device = m.device; this.onStatus(''); return; }
      const j = this.jobs.get(m.id);
      this.jobs.delete(m.id);
      if (m.error) {
        if (j) j.reject(new Error(m.error)); else this.onError(`Voz local: ${m.error}`);
        if (m.fatal) { for (const x of this.jobs.values()) x.reject(new Error(m.error)); this.worker?.terminate(); this.worker = null; this.onStatus(''); }
      } else j?.resolve(m.text);
    };
    this.worker.onerror = (e) => { for (const x of this.jobs.values()) x.reject(new Error(e.message)); this.worker = null; };
    this.worker.postMessage({ load: this.settings.sttModel });
  }

  // ---------- Hablar ----------
  say(text) {
    const t = String(text || '').replace(/https?:\/\/\S+/g, 'enlace').replace(/[*_`#>|]/g, '').trim();
    if (!this.settings.speak || !t) return;
    speechSynthesis.cancel();
    const u = new SpeechSynthesisUtterance(t.slice(0, 900));
    u.lang = this.settings.language === 'es' ? 'es-ES' : this.settings.language;
    u.voice = speechSynthesis.getVoices().find((v) => v.lang.startsWith(this.settings.language)) || null;
    u.rate = 1.1;
    speechSynthesis.speak(u);
  }

  quiet() { speechSynthesis.cancel(); }
}

/** Una orden de parar se cumple aquí mismo, sin esperar al modelo. */
export const isStop = (t) => /^[¡\s]*((para|p[aá]rate|det[eé]n(te)?|stop|cancela|alto|basta|quieto)[\s,.!]*)+$/i.test(t);

/** Respuesta de viva voz a un permiso. Decir que no es fácil; para decir que sí hace falta la palabra: un «sí» suelto puede venir de un vídeo. */
export function answerTo(t) {
  const s = String(t || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z\s]/g, ' ').replace(/\s+/g, ' ').trim();
  if (/^no( |$)/.test(s) && s.length < 40) return false;
  if (/^(si )?(permitir|permitelo|lo permito|te lo permito|te doy permiso|permiso concedido)( por favor| skydesk)?$/.test(s)) return true;
  return null;
}

/** Whisper inventa frases típicas de subtítulos cuando solo oye ruido. */
export function clean(t) {
  const s = String(t || '').replace(/\[[^\]]*\]|\([^)]*\)|♪/g, '').trim();
  if (/^(subt[ií]tulos|gracias por ver|suscr[ií]bete|amara\.org|thanks for watching|thank you\.?$|¡?gracias[.!]?$)/i.test(s)) return '';
  return /[\p{L}\p{N}]/u.test(s) ? s : '';
}

export function wav(pcm) {
  const b = new DataView(new ArrayBuffer(44 + pcm.length * 2));
  const str = (o, s) => [...s].forEach((c, i) => b.setUint8(o + i, c.charCodeAt(0)));
  str(0, 'RIFF'); b.setUint32(4, 36 + pcm.length * 2, true); str(8, 'WAVEfmt ');
  b.setUint32(16, 16, true); b.setUint16(20, 1, true); b.setUint16(22, 1, true); b.setUint32(24, RATE, true); b.setUint32(28, RATE * 2, true); b.setUint16(32, 2, true); b.setUint16(34, 16, true);
  str(36, 'data'); b.setUint32(40, pcm.length * 2, true);
  pcm.forEach((v, i) => b.setInt16(44 + i * 2, Math.max(-1, Math.min(1, v)) * 32767, true));
  return new Uint8Array(b.buffer);
}
