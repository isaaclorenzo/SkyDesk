// Servidor WebSocket mínimo para simular Gemini Live en las pruebas.
import { createHash } from 'node:crypto';
import http from 'node:http';

/** onMessage(mensaje, conexión, número de conexión) */
export async function wsServer(onMessage) {
  const server = http.createServer();
  let count = 0;
  server.on('upgrade', (q, s) => {
    const n = ++count;
    const key = createHash('sha1').update(`${q.headers['sec-websocket-key']}258EAFA5-E914-47DA-95CA-C5AB0DC85B11`).digest('base64');
    s.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${key}\r\n\r\n`);
    const frame = (op, data) => {
      let h = Buffer.from([0x80 | op, data.length]);
      if (data.length > 65535) { h = Buffer.alloc(10); h[0] = 0x80 | op; h[1] = 127; h.writeBigUInt64BE(BigInt(data.length), 2); } else if (data.length > 125) { h = Buffer.alloc(4); h[0] = 0x80 | op; h[1] = 126; h.writeUInt16BE(data.length, 2); }
      if (s.writable) s.write(Buffer.concat([h, data]));
    };
    const conn = {
      send: (o) => frame(2, Buffer.from(JSON.stringify(o))), // Google manda el JSON en mensajes binarios
      close: (code = 1000, reason = '') => { const b = Buffer.alloc(2 + Buffer.byteLength(reason)); b.writeUInt16BE(code); b.write(reason, 2); frame(8, b); },
    };
    let buf = Buffer.alloc(0);
    let parts = [];
    s.on('data', (d) => {
      buf = Buffer.concat([buf, d]);
      while (buf.length >= 2) {
        let len = buf[1] & 127;
        let o = 2;
        if (len === 126) { if (buf.length < 4) return; len = buf.readUInt16BE(2); o = 4; } else if (len === 127) { if (buf.length < 10) return; len = Number(buf.readBigUInt64BE(2)); o = 10; }
        if (buf.length < o + 4 + len) return;
        const [fin, op] = [buf[0] & 128, buf[0] & 15];
        const mask = buf.subarray(o, o + 4);
        const body = Buffer.from(buf.subarray(o + 4, o + 4 + len));
        for (let i = 0; i < len; i++) body[i] ^= mask[i & 3];
        buf = buf.subarray(o + 4 + len);
        if (op === 8) { frame(8, body); s.end(); return; }
        if (op > 2) continue;
        parts.push(body);
        if (fin) { const m = JSON.parse(Buffer.concat(parts)); parts = []; onMessage(m, conn, n); }
      }
    });
    s.on('error', () => {});
  });
  await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
  return { url: `ws://127.0.0.1:${server.address().port}/`, count: () => count, close: () => { server.close(); server.closeAllConnections(); } };
}
