const ring = document.getElementById('ring');
const notes = document.getElementById('notes');
const px = (n) => `${Math.round(n)}px`;

function label(text, x, y) {
  if (!text) return;
  const d = document.createElement('div');
  d.className = 'mark label';
  d.textContent = text;
  notes.append(d);
  // Se coloca donde quepa, sin salirse de la pantalla.
  d.style.left = px(Math.max(8, Math.min(innerWidth - d.offsetWidth - 8, x)));
  d.style.top = px(Math.max(8, Math.min(innerHeight - d.offsetHeight - 8, y)));
}

function annotate(m) {
  const w = m.w / m.k;
  const h = m.h / m.k;
  if (m.kind === 'box' || m.kind === 'circle') {
    const pad = m.kind === 'circle' ? 12 : 5;
    const bw = (w || 48) + pad * 2;
    const bh = (h || 48) + pad * 2;
    const d = document.createElement('div');
    d.className = `mark box ${m.kind}`;
    Object.assign(d.style, { left: px(m.x - bw / 2), top: px(m.y - bh / 2), width: px(bw), height: px(bh), boxSizing: 'border-box' });
    notes.append(d);
    label(m.text, m.x - bw / 2, m.y + bh / 2 + 8 + 40 > innerHeight ? m.y - bh / 2 - 44 : m.y + bh / 2 + 8);
  } else if (m.kind === 'arrow') {
    const dx = m.x > innerWidth / 2 ? -1 : 1;
    const dy = m.y > innerHeight / 2 ? -1 : 1;
    const tip = [m.x + dx * Math.min(w / 2, 10), m.y + (dy * h) / 2];
    const tail = [tip[0] + dx * 70, tip[1] + dy * 60];
    const a = Math.atan2(tip[1] - tail[1], tip[0] - tail[0]);
    const wing = (s) => `${tip[0] - 16 * Math.cos(a + s)},${tip[1] - 16 * Math.sin(a + s)}`;
    const path = `M${tail} L${tip} M${wing(0.5)} L${tip} L${wing(-0.5)}`;
    const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
    s.setAttribute('class', 'mark');
    for (const [c, sw] of [['#1b0d05', 8], ['#ff7a33', 5]]) {
      const p = document.createElementNS(s.namespaceURI, 'path');
      for (const [k, v] of Object.entries({ d: path, stroke: c, 'stroke-width': sw, fill: 'none', 'stroke-linecap': 'round', 'stroke-linejoin': 'round' })) p.setAttribute(k, v);
      s.append(p);
    }
    s.style.cssText = 'left:0;top:0;width:1px;height:1px';
    notes.append(s);
    label(m.text, dx > 0 ? tail[0] : tail[0] - 200, dy > 0 ? tail[1] + 6 : tail[1] - 40);
  } else label(m.text, m.x + w / 2 + 8, m.y - h / 2);
}

sky.on((m) => {
  if (m.type === 'cursor') {
    ring.style.left = px(m.x);
    ring.style.top = px(m.y);
    ring.classList.add('on');
    ring.classList.remove('tap', 'paused');
    if (m.action !== 'hover') { void ring.offsetWidth; ring.classList.add('tap'); }
  } else if (m.type === 'cursor-hide') ring.classList.remove('on');
  else if (m.type === 'takeover') ring.classList.toggle('paused', m.on);
  else if (m.type === 'annotate') annotate(m);
  else if (m.type === 'annotate-clear') notes.replaceChildren();
});
