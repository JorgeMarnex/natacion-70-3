// Gráficos SVG sin dependencias: líneas (con serie escalonada opcional) y barras.
// Marcas finas, rejilla tenue, tooltip al tocar/pasar por encima.
import { esc, parseDate, fmtShort } from './util.js';

const NS = 'http://www.w3.org/2000/svg';
const M = { top: 16, right: 16, bottom: 28, left: 46 };

const TIME_STEPS = [1, 2, 5, 10, 15, 20, 30, 60, 120, 300];

function niceTicks(min, max, count = 4, timeSteps = false) {
  if (min === max) {
    min -= 1;
    max += 1;
  }
  const span = max - min;
  const step0 = span / count;
  const mag = 10 ** Math.floor(Math.log10(step0));
  const step = timeSteps
    ? TIME_STEPS.find((s) => s >= step0) || step0
    : [1, 2, 2.5, 5, 10].map((m) => m * mag).find((s) => s >= step0) || step0;
  const lo = Math.floor(min / step) * step;
  const hi = Math.ceil(max / step) * step;
  const ticks = [];
  for (let v = lo; v <= hi + step / 2; v += step) ticks.push(+v.toFixed(6));
  return { lo, hi, ticks };
}

function makeTooltip(container) {
  let tip = container.querySelector('.chart-tip');
  if (!tip) {
    tip = document.createElement('div');
    tip.className = 'chart-tip';
    container.appendChild(tip);
  }
  return {
    show(html, x, y) {
      tip.innerHTML = html;
      tip.style.display = 'block';
      const w = tip.offsetWidth;
      const cw = container.clientWidth;
      tip.style.left = `${Math.max(4, Math.min(cw - w - 4, x - w / 2))}px`;
      tip.style.top = `${Math.max(0, y - tip.offsetHeight - 12)}px`;
    },
    hide() {
      tip.style.display = 'none';
    },
  };
}

function el(name, attrs = {}, parent) {
  const n = document.createElementNS(NS, name);
  for (const [k, v] of Object.entries(attrs)) n.setAttribute(k, v);
  if (parent) parent.appendChild(n);
  return n;
}

function emptyState(container, msg) {
  container.innerHTML = `<div class="chart-empty">${esc(msg)}</div>`;
}

/**
 * Gráfico de líneas temporal.
 * opts.series: [{ name, color, points:[{x:'YYYY-MM-DD', y:Number, tip?:String}], step?:bool, dashed?:bool, dotsOnly?:bool }]
 * opts.yFormat(v), opts.invert (más arriba = valor menor), opts.height
 */
export function lineChart(container, opts) {
  const all = opts.series.flatMap((s) => s.points);
  if (!opts.series.some((s) => !s.reference && s.points.length)) return emptyState(container, opts.empty || 'Aún no hay datos');
  container.innerHTML = '';
  container.classList.add('chart');
  const W = container.clientWidth || 320;
  const H = opts.height || 200;
  const iw = W - M.left - M.right;
  const ih = H - M.top - M.bottom;
  const xs = all.map((p) => parseDate(p.x).getTime());
  let xmin = Math.min(...xs);
  let xmax = Math.max(...xs);
  if (opts.xDomain) [xmin, xmax] = opts.xDomain.map((d) => parseDate(d).getTime());
  if (xmin === xmax) {
    xmin -= 3 * 864e5;
    xmax += 3 * 864e5;
  }
  const ys = all.map((p) => p.y);
  const pad = (Math.max(...ys) - Math.min(...ys)) * 0.1 || 1;
  const { lo, hi, ticks } = niceTicks(Math.min(...ys) - (opts.zeroBase ? 0 : pad), Math.max(...ys) + pad, 4, !!opts.timeAxis);
  const y0 = opts.zeroBase ? Math.min(0, lo) : lo;
  const sx = (t) => M.left + ((t - xmin) / (xmax - xmin)) * iw;
  const sy = (v) => (opts.invert ? M.top + ((v - y0) / (hi - y0)) * ih : M.top + ih - ((v - y0) / (hi - y0)) * ih);

  const svg = el('svg', { width: W, height: H, viewBox: `0 0 ${W} ${H}`, role: 'img', 'aria-label': opts.label || '' }, container);
  // Rejilla y eje Y
  for (const t of ticks.filter((t) => t >= y0)) {
    el('line', { x1: M.left, x2: W - M.right, y1: sy(t), y2: sy(t), class: 'grid' }, svg);
    const tx = el('text', { x: M.left - 6, y: sy(t) + 4, class: 'tick', 'text-anchor': 'end' }, svg);
    tx.textContent = opts.yFormat ? opts.yFormat(t) : t;
  }
  // Eje X: unas pocas fechas
  const nX = Math.max(2, Math.min(5, Math.floor(iw / 70)));
  for (let i = 0; i < nX; i++) {
    const t = xmin + ((xmax - xmin) * i) / (nX - 1);
    const d = new Date(t);
    const iso = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
    const tx = el('text', { x: sx(t), y: H - 8, class: 'tick', 'text-anchor': i === 0 ? 'start' : i === nX - 1 ? 'end' : 'middle' }, svg);
    tx.textContent = fmtShort(iso);
  }
  if (opts.markers) {
    for (const mk of opts.markers) {
      const t = parseDate(mk.x).getTime();
      if (t < xmin || t > xmax) continue;
      el('line', { x1: sx(t), x2: sx(t), y1: M.top, y2: M.top + ih, class: 'marker-line' }, svg);
      const tx = el('text', { x: sx(t) - 4, y: M.top + 10, class: 'tick', 'text-anchor': 'end' }, svg);
      tx.textContent = mk.label;
    }
  }

  const hitPoints = [];
  for (const s of opts.series) {
    const pts = [...s.points].sort((a, b) => a.x.localeCompare(b.x));
    if (!pts.length) continue;
    if (!s.dotsOnly) {
      let d = '';
      pts.forEach((p, i) => {
        const X = sx(parseDate(p.x).getTime());
        const Y = sy(p.y);
        if (i === 0) d += `M${X},${Y}`;
        else if (s.step) d += `H${X}V${Y}`;
        else d += `L${X},${Y}`;
      });
      if (s.step && s.stepEnd) d += `H${sx(parseDate(s.stepEnd).getTime())}`;
      el('path', { d, fill: 'none', stroke: s.color, 'stroke-width': 2, 'stroke-linejoin': 'round', 'stroke-linecap': 'round', 'stroke-dasharray': s.dashed ? '6 5' : 'none', opacity: s.reference ? 0.8 : 1 }, svg);
    }
    if (!s.reference) {
      for (const p of pts) {
        const X = sx(parseDate(p.x).getTime());
        const Y = sy(p.y);
        if (!s.noDots) el('circle', { cx: X, cy: Y, r: 5, fill: s.color, stroke: 'var(--card)', 'stroke-width': 2 }, svg);
        hitPoints.push({ X, Y, p, s });
      }
    }
  }
  if (opts.endLabel && hitPoints.length) {
    const last = hitPoints.reduce((a, b) => (b.X > a.X ? b : a));
    const tx = el('text', { x: Math.min(last.X, W - M.right), y: last.Y - 10, class: 'end-label', 'text-anchor': 'end' }, svg);
    tx.textContent = opts.yFormat ? opts.yFormat(last.p.y) : last.p.y;
  }

  // Capa de interacción
  const tip = makeTooltip(container);
  const cross = el('line', { y1: M.top, y2: M.top + ih, class: 'crosshair', style: 'display:none' }, svg);
  const overlay = el('rect', { x: M.left, y: 0, width: iw, height: H, fill: 'transparent' }, svg);
  const onMove = (ev) => {
    const r = svg.getBoundingClientRect();
    const px = (ev.touches ? ev.touches[0].clientX : ev.clientX) - r.left;
    if (!hitPoints.length) return;
    const nearest = hitPoints.reduce((a, b) => (Math.abs(b.X - px) < Math.abs(a.X - px) ? b : a));
    const same = hitPoints.filter((h) => Math.abs(h.X - nearest.X) < 1);
    cross.setAttribute('x1', nearest.X);
    cross.setAttribute('x2', nearest.X);
    cross.style.display = '';
    const rows = same
      .map((h) => `<div><span class="sw" style="background:${h.s.color}"></span>${esc(h.s.name)}: <b>${esc(opts.yFormat ? opts.yFormat(h.p.y) : h.p.y)}</b></div>${h.p.tip ? `<div class="muted">${esc(h.p.tip)}</div>` : ''}`)
      .join('');
    tip.show(`<div class="muted">${fmtShort(nearest.p.x)}</div>${rows}`, nearest.X, nearest.Y);
  };
  const onLeave = () => {
    cross.style.display = 'none';
    tip.hide();
  };
  overlay.addEventListener('pointermove', onMove);
  overlay.addEventListener('pointerdown', onMove);
  overlay.addEventListener('pointerleave', onLeave);
}

/**
 * Columnas. opts.bars: [{ label, value, color, tip }]
 */
export function barChart(container, opts) {
  if (!opts.bars.length || !opts.bars.some((b) => b.value > 0)) return emptyState(container, opts.empty || 'Aún no hay datos');
  container.innerHTML = '';
  container.classList.add('chart');
  const W = container.clientWidth || 320;
  const H = opts.height || 200;
  const iw = W - M.left - M.right;
  const ih = H - M.top - M.bottom;
  const max = Math.max(...opts.bars.map((b) => b.value), opts.minMax || 0);
  const { hi, ticks } = niceTicks(0, max, 4);
  const band = iw / opts.bars.length;
  const bw = Math.min(24, Math.max(3, band - 2));
  const sy = (v) => M.top + ih - (v / hi) * ih;
  const svg = el('svg', { width: W, height: H, viewBox: `0 0 ${W} ${H}`, role: 'img', 'aria-label': opts.label || '' }, container);
  for (const t of ticks) {
    el('line', { x1: M.left, x2: W - M.right, y1: sy(t), y2: sy(t), class: t === 0 ? 'baseline' : 'grid' }, svg);
    const tx = el('text', { x: M.left - 6, y: sy(t) + 4, class: 'tick', 'text-anchor': 'end' }, svg);
    tx.textContent = opts.yFormat ? opts.yFormat(t) : t.toLocaleString('es-ES');
  }
  const tip = makeTooltip(container);
  const every = Math.ceil(opts.bars.length / Math.max(2, Math.floor(iw / 60)));
  opts.bars.forEach((b, i) => {
    const cx = M.left + band * i + band / 2;
    const h = (b.value / hi) * ih;
    if (h > 0) {
      const r = Math.min(4, bw / 2, h);
      const x = cx - bw / 2;
      const y = M.top + ih - h;
      // Extremo de datos redondeado (4 px), base recta
      const d = `M${x},${M.top + ih}V${y + r}Q${x},${y} ${x + r},${y}H${x + bw - r}Q${x + bw},${y} ${x + bw},${y + r}V${M.top + ih}Z`;
      el('path', { d, fill: b.color }, svg);
    }
    if (i % every === 0) {
      const tx = el('text', { x: cx, y: H - 8, class: 'tick', 'text-anchor': 'middle' }, svg);
      tx.textContent = b.label;
    }
    const hit = el('rect', { x: M.left + band * i, y: M.top, width: band, height: ih, fill: 'transparent' }, svg);
    const show = () => tip.show(b.tip || `${b.label}: ${b.value}`, cx, M.top + ih - h);
    hit.addEventListener('pointerenter', show);
    hit.addEventListener('pointerdown', show);
    hit.addEventListener('pointerleave', () => tip.hide());
  });
}
