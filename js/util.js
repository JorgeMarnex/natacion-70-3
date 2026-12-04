// Utilidades: fechas locales (YYYY-MM-DD), tiempos (m:ss), HTML.

export const pad = (n) => String(n).padStart(2, '0');

export function parseDate(s) {
  const [y, m, d] = s.split('-').map(Number);
  return new Date(y, m - 1, d);
}

export function fmtISO(d) {
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
}

export const todayISO = () => fmtISO(new Date());

export function addDays(s, n) {
  const d = parseDate(s);
  d.setDate(d.getDate() + n);
  return fmtISO(d);
}

/** Lunes de la semana que contiene la fecha. */
export function mondayOf(s) {
  const d = parseDate(s);
  d.setDate(d.getDate() - ((d.getDay() + 6) % 7));
  return fmtISO(d);
}

export const daysBetween = (a, b) => Math.round((parseDate(b) - parseDate(a)) / 86400000);

export const MESES = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
export const MESES_LARGOS = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];
const DIAS = ['domingo', 'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado'];

export function fmtShort(s) {
  const d = parseDate(s);
  return `${d.getDate()} ${MESES[d.getMonth()]}`;
}

export function fmtLong(s) {
  const d = parseDate(s);
  return `${DIAS[d.getDay()]} ${d.getDate()} ${MESES[d.getMonth()]} ${d.getFullYear()}`;
}

export function fmtDayName(s) {
  return DIAS[parseDate(s).getDay()];
}

/**
 * Convierte un tiempo escrito a segundos. Acepta:
 * "6:58", "6:58.4", "6.58" (teclado iPhone), "658" (=6:58), "1:02:03", "45" (segundos).
 */
export function parseTime(input) {
  if (input == null) return null;
  let s = String(input).trim().replace(',', '.');
  if (!s) return null;
  if (s.includes(':')) {
    const parts = s.split(':').map(Number);
    if (parts.some((p) => Number.isNaN(p))) return null;
    return parts.reduce((acc, p) => acc * 60 + p, 0);
  }
  if (/^\d+\.\d{1,2}$/.test(s)) {
    // "6.58" → 6:58 (el teclado decimal del iPhone no tiene ":")
    const [m, sec] = s.split('.');
    const secN = Number(sec.length === 1 ? sec + '0' : sec);
    if (secN >= 60) return null;
    return Number(m) * 60 + secN;
  }
  if (/^\d+$/.test(s)) {
    if (s.length <= 2) return Number(s);
    const secN = Number(s.slice(-2));
    if (secN >= 60) return null;
    return Number(s.slice(0, -2)) * 60 + secN;
  }
  return null;
}

export function fmtTime(sec, { decimals = false } = {}) {
  if (sec == null || Number.isNaN(sec)) return '–';
  const neg = sec < 0;
  let t = Math.abs(sec);
  if (!decimals) t = Math.round(t);
  const h = Math.floor(t / 3600);
  const m = Math.floor((t % 3600) / 60);
  const s = t % 60;
  const sStr = decimals ? s.toFixed(1).padStart(4, '0') : pad(Math.round(s));
  const body = h ? `${h}:${pad(m)}:${sStr}` : `${m}:${sStr}`;
  return (neg ? '-' : '') + body;
}

export function esc(str) {
  return String(str ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

export const uid = () => Math.random().toString(36).slice(2, 10) + Date.now().toString(36).slice(-4);

export function fmtNum(n) {
  return n == null ? '–' : Math.round(n).toLocaleString('es-ES');
}

export async function copyText(text) {
  try {
    await navigator.clipboard.writeText(text);
    return true;
  } catch {
    const ta = document.createElement('textarea');
    ta.value = text;
    document.body.appendChild(ta);
    ta.select();
    const ok = document.execCommand('copy');
    ta.remove();
    return ok;
  }
}
