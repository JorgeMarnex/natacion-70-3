// Lógica del plan: CSS y zonas, semanas de carga/descarga, progresión de la serie larga,
// métricas de sesión.
import { addDays, mondayOf, parseTime, fmtTime, daysBetween } from './util.js';

// ---------- CSS y zonas ----------

export function cssFromTest(t400, t200) {
  return (t400 - t200) / 2;
}

/** Desfases respecto al CSS (s/100 m): [más rápido, más lento]; null = abierto. */
export const ZONE_DEFS = [
  { id: 'Z1', nombre: 'Recuperación', uso: 'Recuperación, calentamiento', fast: 20, slow: null },
  { id: 'Z2', nombre: 'Aeróbico', uso: 'Aeróbico / resistencia', fast: 10, slow: 17 },
  { id: 'Z3', nombre: 'Tempo', uso: 'Tempo / ritmo de carrera', fast: 4, slow: 9 },
  { id: 'Z4', nombre: 'Umbral', uso: 'Umbral (CSS)', fast: -3, slow: 2 },
  { id: 'Z5', nombre: 'Velocidad', uso: 'Velocidad', fast: null, slow: -8 },
];

export function computeZones(cssSec) {
  const css = Math.round(cssSec);
  return ZONE_DEFS.map((z) => {
    const fast = z.fast == null ? null : css + z.fast;
    const slow = z.slow == null ? null : css + z.slow;
    let label;
    if (fast == null) label = `< ${fmtTime(slow)}`;
    else if (slow == null) label = `> ${fmtTime(fast)}`;
    else label = `${fmtTime(fast)} – ${fmtTime(slow)}`;
    const rel = z.fast == null ? `CSS ${z.slow} s o más` : z.slow == null ? `CSS +${z.fast} s o más` : `CSS ${sign(z.fast)} a ${sign(z.slow)} s`;
    return { ...z, fastSec: fast, slowSec: slow, label, rel };
  });
}
const sign = (n) => (n > 0 ? `+${n}` : `${n}`);

export function latestCss(state, atDate = null) {
  const tests = [...state.cssTests]
    .filter((t) => !atDate || t.fecha <= atDate)
    .sort((a, b) => a.fecha.localeCompare(b.fecha));
  const t = tests[tests.length - 1] || [...state.cssTests].sort((a, b) => a.fecha.localeCompare(b.fecha))[0];
  return t ? { ...t, css: cssFromTest(t.t400, t.t200) } : null;
}

/** Ritmo /100 m para una serie: el que fija el coach o el de la zona según el CSS vigente. */
export function seriesPace(serie, zones) {
  if (Array.isArray(serie.ritmo_objetivo_100m) && serie.ritmo_objetivo_100m.length) {
    const [a, b] = serie.ritmo_objetivo_100m.map(parseTime);
    return { fast: a, slow: b ?? a, label: serie.ritmo_objetivo_100m.join(' – '), source: 'coach' };
  }
  if (!serie.zona || !zones) return null;
  const ids = String(serie.zona).toUpperCase().match(/Z[1-5]/g);
  if (!ids) return null;
  const zs = ids.map((id) => zones.find((z) => z.id === id)).filter(Boolean);
  if (!zs.length) return null;
  // Rango de zonas (p. ej. "Z2-Z4"): desde la más lenta a la más rápida.
  const slowest = zs.reduce((a, b) => (Number(a.id[1]) < Number(b.id[1]) ? a : b));
  const fastest = zs.reduce((a, b) => (Number(a.id[1]) > Number(b.id[1]) ? a : b));
  const fast = fastest.fastSec;
  const slow = slowest.slowSec;
  let label;
  if (fast == null) label = `< ${fmtTime(slow)}`;
  else if (slow == null) label = `> ${fmtTime(fast)}`;
  else label = `${fmtTime(fast)} – ${fmtTime(slow)}`;
  return { fast, slow, label, source: 'zona' };
}

/** Tiempo objetivo por repetición, si hay ritmo. */
export function repTarget(serie, pace) {
  if (!pace || pace.fast == null || pace.slow == null) return null;
  const k = serie.distancia_m / 100;
  return `${fmtTime(pace.fast * k)} – ${fmtTime(pace.slow * k)}`;
}

// ---------- Semanas ----------

export const WEEK_TYPES = {
  carga: { label: 'Carga', objetivo: 2 },
  descarga: { label: 'Descarga', objetivo: 1 },
  descanso: { label: 'Descanso', objetivo: 0 },
  carrera: { label: 'Carrera', objetivo: 1 },
};

/**
 * Genera todas las semanas desde el inicio del plan hasta la de la carrera.
 * Por defecto: 2 de carga + 1 de descarga. Un cambio manual reinicia el ciclo
 * desde esa semana (si marcas una descarga antes, el ciclo se desplaza).
 */
export function buildWeeks(state) {
  const { planStart, baseEnd, raceDate } = state.config;
  const raceMon = mondayOf(raceDate);
  const weeks = [];
  let cargas = 0;
  for (let mon = mondayOf(planStart); mon <= raceMon; mon = addDays(mon, 7)) {
    let tipo = state.weekTypes[mon];
    const manual = !!tipo;
    if (mon === raceMon) tipo = tipo || 'carrera';
    if (!tipo) tipo = cargas >= 2 ? 'descarga' : 'carga';
    cargas = tipo === 'carga' ? cargas + 1 : 0;
    const fase = mon === raceMon ? 'carrera' : mon <= baseEnd ? 'base' : 'especifica';
    weeks.push({ mon, sun: addDays(mon, 6), tipo, manual, fase, index: weeks.length });
  }
  return weeks;
}

export function weekFor(weeks, date) {
  const mon = mondayOf(date);
  return weeks.find((w) => w.mon === mon) || null;
}

// ---------- Progresión de la serie larga (sesión B) ----------

export const PROGRESION = [
  { periodo: 'Dic 2026 – Ene 2027', desde: '2026-11-30', hasta: '2027-01-31', pasos: [[3, 300], [4, 300], [6, 300]] },
  { periodo: 'Feb – Mar 2027', desde: '2027-02-01', hasta: '2027-03-31', pasos: [[4, 400], [3, 500]] },
  { periodo: 'Abr – May 2027', desde: '2027-04-01', hasta: '2027-05-31', pasos: [[3, 600], [2, 800]] },
  { periodo: 'Jun – Jul 2027', desde: '2027-06-01', hasta: '2027-07-31', pasos: [[2, 1000], [1, 1500]] },
  { periodo: 'Ago – Sep 2027', desde: '2027-08-01', hasta: '2027-09-30', pasos: [[1, 2000]], nota: 'a ritmo de carrera (ideal: aguas abiertas + neopreno)' },
];

export const pasoLabel = ([reps, dist]) => (reps === 1 ? `${dist.toLocaleString('es-ES')} m seguidos` : `${reps}x${dist}`);

/** Reparte los pasos de cada periodo entre sus semanas de carga. Devuelve Map lunes → {paso, periodo}. */
export function plannedLongSeries(weeks) {
  const map = new Map();
  for (const p of PROGRESION) {
    const ws = weeks.filter((w) => w.tipo === 'carga' && w.sun >= p.desde && w.mon <= p.hasta);
    ws.forEach((w, i) => {
      const idx = Math.min(p.pasos.length - 1, Math.floor((i * p.pasos.length) / ws.length));
      map.set(w.mon, { paso: p.pasos[idx], periodo: p });
    });
  }
  return map;
}

// ---------- Métricas de sesión ----------

export const serieKey = (bi, si) => `${bi}.${si}`;

/** Series cuyo tiempo se registra (registrar_tiempos o, si no hay, el bloque "Principal"). */
export function timedSeries(session) {
  const out = [];
  session.bloques.forEach((b, bi) =>
    b.series.forEach((s, si) => {
      if (s.registrar_tiempos) out.push({ bloque: b, serie: s, bi, si, key: serieKey(bi, si) });
    })
  );
  if (out.length) return out;
  session.bloques.forEach((b, bi) => {
    if (/principal/i.test(b.nombre)) b.series.forEach((s, si) => out.push({ bloque: b, serie: s, bi, si, key: serieKey(bi, si) }));
  });
  return out;
}

/** Serie principal: la de mayor volumen entre las cronometradas. */
export function mainSet(session) {
  const ts = timedSeries(session);
  if (!ts.length) return null;
  return ts.reduce((a, b) => (b.serie.reps * b.serie.distancia_m > a.serie.reps * a.serie.distancia_m ? b : a));
}

/** Ritmo medio /100 m de la serie principal según los tiempos registrados. */
export function mainPace(session) {
  const m = mainSet(session);
  if (!m) return null;
  const times = (session.resultado?.tiempos?.[m.key] || []).map(parseTime).filter((t) => t > 0);
  if (!times.length) return null;
  const total = times.reduce((a, b) => a + b, 0);
  return { pace: (total / (times.length * m.serie.distancia_m)) * 100, times, main: m };
}

export function sessionDistance(session) {
  if (session.resultado?.distancia_real_m) return Number(session.resultado.distancia_real_m);
  const sum = session.bloques.reduce((acc, b) => acc + b.series.reduce((a, s) => a + (s.reps || 1) * (s.distancia_m || 0), 0), 0);
  return sum || session.distancia_total_m || 0;
}

export const isDone = (s) => !!s.resultado?.completada;

export function countdown(from, to) {
  return daysBetween(from, to);
}
