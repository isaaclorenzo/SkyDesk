// Servidor MCP mínimo (HTTP, solo 127.0.0.1, con token) para que Claude Code y OpenCode usen las herramientas de SkyDesk.
import http from 'node:http';
import { randomBytes, timingSafeEqual } from 'node:crypto';

const PROTOCOLS = ['2025-11-25', '2025-06-18', '2025-03-26', '2024-11-05'];

export class McpServer {
  constructor({ tools, call }) {
    this.tools = tools;
    this.call = call;
    this.token = randomBytes(32).toString('hex');
  }

  async start() {
    if (this.server) return;
    this.server = http.createServer((q, s) => this.handle(q, s).catch(() => { if (!s.headersSent) s.writeHead(500); s.end(); }));
    this.server.requestTimeout = 0;
    await new Promise((ok, ko) => { this.server.once('error', ko); this.server.listen(0, '127.0.0.1', ok); });
    this.url = `http://127.0.0.1:${this.server.address().port}/mcp`;
  }

  authorized(q) {
    const got = Buffer.from(String(q.headers.authorization || ''));
    const want = Buffer.from(`Bearer ${this.token}`);
    return got.length === want.length && timingSafeEqual(got, want);
  }

  async handle(q, s) {
    if (!/^127\.0\.0\.1:\d+$/.test(q.headers.host || '') || q.headers.origin || !this.authorized(q)) { s.writeHead(401).end(); return; }
    if (q.method === 'DELETE') { s.writeHead(200).end(); return; }
    if (q.method !== 'POST') { s.writeHead(405, { Allow: 'POST' }).end(); return; }
    let body = '';
    for await (const c of q) { body += c; if (body.length > 2e6) { s.writeHead(413).end(); return; } }
    let m;
    try { m = JSON.parse(body); } catch { s.writeHead(400).end(); return; }
    const batch = Array.isArray(m);
    const out = (await Promise.all([].concat(m).map((x) => this.rpc(x)))).filter(Boolean);
    if (!out.length) { s.writeHead(202).end(); return; }
    s.writeHead(200, { 'Content-Type': 'application/json' });
    s.end(JSON.stringify(batch ? out : out[0]));
  }

  async rpc({ id, method, params }) {
    if (id === undefined) return null;
    const ok = (result) => ({ jsonrpc: '2.0', id, result });
    switch (method) {
      case 'initialize': {
        const v = params?.protocolVersion;
        return ok({ protocolVersion: PROTOCOLS.includes(v) ? v : PROTOCOLS[0], capabilities: { tools: {} }, serverInfo: { name: 'skydesk', version: '0.1.0' } });
      }
      case 'ping': return ok({});
      case 'tools/list': return ok({ tools: this.tools.map((t) => ({ name: t.name, description: t.description, inputSchema: t.parameters })) });
      case 'tools/call': {
        const r = await this.call(params.name, params.arguments || {});
        const content = [{ type: 'text', text: r.text }];
        if (r.image) content.push({ type: 'image', data: r.image.toString('base64'), mimeType: 'image/jpeg' });
        return ok({ content, isError: !!r.isError });
      }
      default: return { jsonrpc: '2.0', id, error: { code: -32601, message: 'Method not found' } };
    }
  }

  stop() { this.server?.closeAllConnections?.(); this.server?.close(); this.server = null; }
}
