const ring = document.getElementById('ring');
const work = document.getElementById('work');
const notes = document.getElementById('notes');
const px = (n) => `${Math.round(n)}px`;
const SIZES = { small: 20, normal: 30, large: 46 };

function put(cls, m) {
  const d = document.createElement('div');
  d.className = `mark ${cls}`;
  if (m.color) d.style.setProperty('--c', m.color);
  notes.append(d);
  return d;
}
/** Coloca un texto donde quepa, sin salirse de la pantalla. */
function fit(d, x, y) {
  d.style.left = px(Math.max(8, Math.min(innerWidth - d.offsetWidth - 8, x)));
  d.style.top = px(Math.max(8, Math.min(innerHeight - d.offsetHeight - 8, y)));
}
function label(m, x, y) {
  if (!m.text) return;
  const d = put('label', m);
  d.textContent = m.text;
  fit(d, x, y);
}
function stroke(path, m, solid) {
  const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
  s.setAttribute('class', 'mark');
  if (m.color) s.style.setProperty('--c', m.color);
  for (const [c, sw] of [['var(--edge)', 8], ['var(--c)', 5]]) {
    const p = document.createElementNS(s.namespaceURI, 'path');
    p.setAttribute('d', path);
    p.setAttribute('pathLength', 1);
    p.style.cssText = `stroke:${c};stroke-width:${sw}`;
    if (solid && c === 'var(--c)') p.setAttribute('class', 'solid');
    s.append(p);
  }
  notes.append(s);
}
function style(cap) {
  const r = document.documentElement.style;
  r.setProperty('--cap-text', cap.text);
  r.setProperty('--cap-back', cap.back);
  r.setProperty('--cap-size', px(SIZES[cap.size] || SIZES.normal));
}

function annotate(m) {
  const w = m.w / m.k;
  const h = m.h / m.k;
  if (m.kind === 'box' || m.kind === 'circle') {
    const pad = m.kind === 'circle' ? 12 : 5;
    const bw = (w || 48) + pad * 2;
    const bh = (h || 48) + pad * 2;
    Object.assign(put(`box ${m.kind}${m.fill ? ' fill' : ''}`, m).style, { left: px(m.x - bw / 2), top: px(m.y - bh / 2), width: px(bw), height: px(bh) });
    label(m, m.x - bw / 2, m.y + bh / 2 + 8 + 40 > innerHeight ? m.y - bh / 2 - 44 : m.y + bh / 2 + 8);
  } else if (m.kind === 'arrow') {
    const dx = m.x > innerWidth / 2 ? -1 : 1;
    const dy = m.y > innerHeight / 2 ? -1 : 1;
    const tip = [m.x + dx * Math.min(w / 2, 10), m.y + (dy * h) / 2];
    const tail = [tip[0] + dx * 70, tip[1] + dy * 60];
    const a = Math.atan2(tip[1] - tail[1], tip[0] - tail[0]);
    const wing = (s) => `${tip[0] - 16 * Math.cos(a + s)},${tip[1] - 16 * Math.sin(a + s)}`;
    stroke(`M${tail} L${tip} L${wing(0.5)} M${tip} L${wing(-0.5)}`, m);
    label(m, dx > 0 ? tail[0] : tail[0] - 200, dy > 0 ? tail[1] + 6 : tail[1] - 40);
  } else if (m.kind === 'line') {
    stroke(`M${m.points.map((p) => p.map(Math.round)).join(' L')}${m.fill ? 'Z' : ''}`, m, m.fill);
    label(m, m.x + 10, m.y + 10);
  } else if (m.kind === 'text') {
    if (!m.text) return;
    style(m.cap);
    const d = put('caption', m);
    d.textContent = m.text;
    if (m.color) d.style.color = m.color;
    fit(d, m.x - d.offsetWidth / 2, m.y - d.offsetHeight / 2);
  } else label(m, m.x + w / 2 + 8, m.y - h / 2);
}

sky.on((m) => {
  if (m.type === 'cursor') {
    ring.style.left = px(m.x);
    ring.style.top = px(m.y);
    ring.classList.add('on');
    ring.classList.remove('tap', 'paused');
    if (m.action !== 'hover') { void ring.offsetWidth; ring.classList.add('tap'); }
  } else if (m.type === 'cursor-hide') ring.classList.remove('on');
  else if (m.type === 'work') { work.classList.toggle('on', m.on); work.classList.remove('paused'); } else if (m.type === 'takeover') { ring.classList.toggle('paused', m.on); work.classList.toggle('paused', m.on); } else if (m.type === 'annotate') annotate(m);
  else if (m.type === 'style') style(m.cap);
  else if (m.type === 'annotate-clear') notes.replaceChildren();
});
