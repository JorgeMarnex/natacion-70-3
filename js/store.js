// Persistencia en localStorage + normalización de sesiones importadas.
import { uid, parseTime } from './util.js';
import { timedSeries } from './plan.js';

const KEY = 'ironman-natacion-v1';

export const MATERIAL = ['aletas', 'snorkel', 'pull-tabla', 'palas', 'neopreno'];

export const STAMINA = [
  'Flotación relajada',
  'Mueve esa tabla (b)',
  'Mueve esa tabla (c)',
  'Mueve esa tabla (d)',
  'El pecho bajo presión',
  'Mezcla de respiración y posición',
  'Combinación de rotación y patada (corta)',
  'Combinación de rotación y patada (media)',
  'Respiración + alineación = velocidad',
  'Fundamentos de posición y respiración',
  'Alineación de la cabeza',
  'Resistencia con rotación y patada (2 series)',
  'Resistencia con rotación y patada (3 series)',
  'Los sprints son… ¡divertidos!',
  'Tempo y potencia',
  'El monstruo del agarre',
  'Preparación de resistencia en aguas abiertas',
  'Fuerza en aguas abiertas',
  'Natación de la semana de carrera',
  'Tapering precarrera (20x100)',
  'Activación precarrera en aguas abiertas',
];

const SEED_SESSION = {
  fecha: '2026-12-04',
  tipo_semana: 'carga',
  tipo_sesion: 'resistencia',
  titulo: 'Resistencia 3x300 + técnica',
  distancia_total_m: 2000,
  duracion_estimada_min: 52,
  piscina_m: 25,
  material: ['aletas', 'snorkel', 'pull-tabla', 'palas'],
  notas_coach: 'Primera sesión de resistencia del plan. Lo importante es que los tres 300 salgan iguales, dentro del rango 6:55-7:05. Si las palas molestan al hombro, quítalas.',
  bloques: [
    { nombre: 'Calentamiento', objetivo: 'Entrar en calor poco a poco y soltar hombros antes de trabajar.', series: [{ reps: 1, distancia_m: 300, descripcion: 'Suave, estilo libre a elección', descanso_s: 0, material: [], zona: 'Z1', rpe: '3' }] },
    {
      nombre: 'Técnica',
      objetivo: 'Trabajar la posición de lado, la brazada larga y la eficiencia (brazadas por largo).',
      series: [
        { reps: 2, distancia_m: 50, descripcion: 'Patada lateral 25 dcha + 25 izda', descanso_s: 15, material: ['aletas'], zona: 'Z1', rpe: '3-4' },
        { reps: 2, distancia_m: 50, descripcion: 'Catch-up 25 ejercicio + 25 nado', descanso_s: 15, material: ['snorkel'], zona: 'Z1', rpe: '3-4' },
        { reps: 2, distancia_m: 50, descripcion: 'Nado contando brazadas (menos en el 2º 25)', descanso_s: 15, material: [], zona: 'Z2', rpe: '3-4' },
      ],
    },
    { nombre: 'Activación', objetivo: 'Despertar el cuerpo subiendo la intensidad antes de la serie principal.', series: [{ reps: 2, distancia_m: 50, descripcion: 'Progresivos suave → fuerte', descanso_s: 15, material: [], zona: 'Z2-Z4', rpe: '4→7' }] },
    {
      nombre: 'Principal',
      objetivo: 'Resistencia: nadar seguido a ritmo constante. Es la clave para los 1,9 km de Cascais.',
      series: [{ reps: 3, distancia_m: 300, descripcion: 'Ritmo constante; respirar cada 3 en el 2º', descanso_s: 30, material: [], zona: 'Z2', ritmo_objetivo_100m: ['2:18', '2:22'], rpe: '5-6', registrar_tiempos: true }],
    },
    {
      nombre: 'Pull',
      objetivo: 'Fuerza de brazos y practicar el avistamiento que usarás en el mar.',
      series: [
        { reps: 2, distancia_m: 50, descripcion: 'Pull con avistamiento cada 6-8 brazadas en los últimos 25', descanso_s: 15, material: ['pull-tabla'], zona: 'Z2' },
        { reps: 2, distancia_m: 50, descripcion: 'Pull + palas con avistamiento cada 6-8 brazadas en los últimos 25', descanso_s: 15, material: ['pull-tabla', 'palas'], zona: 'Z2' },
      ],
    },
    { nombre: 'Vuelta a la calma', objetivo: 'Bajar pulsaciones y soltar.', series: [{ reps: 1, distancia_m: 200, descripcion: '100 libre suave + 100 alternando 25 espalda / 25 libre', descanso_s: 0, material: [], zona: 'Z1', rpe: '2-3' }] },
  ],
  apple_watch: [
    'Calentamiento 300 m',
    'Trabajo 300 m (técnica)',
    'Recuperación abierta',
    'Trabajo 100 m (progresivos)',
    'Recuperación 30 s',
    '[Trabajo 300 m → Recuperación 30 s] x3 (la última, abierta)',
    'Trabajo 200 m (pull)',
    'Enfriamiento 200 m',
  ],
};

function defaultState() {
  return {
    version: 1,
    config: {
      planStart: '2026-11-30',
      baseEnd: '2027-06-06',
      raceDate: '2027-10-23',
      raceName: 'Ironman 70.3 Cascais',
      piscina_m: 25,
    },
    cssTests: [{ id: uid(), fecha: '2026-11-30', t400: 480, t200: 225, notas: 'Primer test' }],
    weekTypes: {},
    sessions: [normalizeSession(SEED_SESSION)],
    templates: [],
  };
}

let state = null;
const listeners = new Set();

export function load() {
  try {
    const raw = localStorage.getItem(KEY);
    state = raw ? migrate(JSON.parse(raw)) : defaultState();
  } catch (e) {
    console.error('No se pudo leer el estado, se crea uno nuevo', e);
    state = defaultState();
  }
  return state;
}

function migrate(s) {
  const d = defaultState();
  return {
    ...d,
    ...s,
    config: { ...d.config, ...(s.config || {}) },
    weekTypes: s.weekTypes || {},
    sessions: (s.sessions || []).map(normalizeSession),
    templates: (s.templates || []).map(normalizeSession),
    cssTests: s.cssTests || d.cssTests,
  };
}

export const getState = () => state;

export function save() {
  localStorage.setItem(KEY, JSON.stringify(state));
  listeners.forEach((fn) => fn(state));
}

export function update(fn) {
  fn(state);
  save();
}

export function replaceState(newState) {
  state = migrate(newState);
  save();
}

export function resetState() {
  state = defaultState();
  save();
}

// ---------- Normalización ----------

const toArr = (v) => (Array.isArray(v) ? v : v ? [v] : []);

export function normalizeSerie(s = {}) {
  return {
    ...s,
    reps: Number(s.reps) || 1,
    distancia_m: Number(s.distancia_m) || 0,
    descripcion: s.descripcion || '',
    descanso_s: Number(s.descanso_s) || 0,
    material: toArr(s.material),
    zona: s.zona || '',
  };
}

export function emptyResult() {
  return {
    completada: false,
    tiempos: {},
    brazadas_por_largo: null,
    rpe_global: null,
    hombro: 0,
    molestias: '',
    sensaciones: '',
    notas: '',
    distancia_real_m: null,
  };
}

export function normalizeSession(raw = {}) {
  const s = {
    id: raw.id || uid(),
    fecha: raw.fecha || null,
    tipo_semana: raw.tipo_semana || '',
    tipo_sesion: raw.tipo_sesion || 'tecnica',
    origen: raw.origen || '',
    titulo: raw.titulo || 'Sesión de natación',
    distancia_total_m: Number(raw.distancia_total_m) || 0,
    duracion_estimada_min: Number(raw.duracion_estimada_min) || null,
    piscina_m: Number(raw.piscina_m) || 25,
    material: toArr(raw.material),
    notas_coach: raw.notas_coach || '',
    bloques: toArr(raw.bloques).map((b) => ({ nombre: b.nombre || 'Bloque', objetivo: b.objetivo || '', series: toArr(b.series).map(normalizeSerie) })),
    apple_watch: toArr(raw.apple_watch),
  };
  if (!s.distancia_total_m) {
    s.distancia_total_m = s.bloques.reduce((a, b) => a + b.series.reduce((x, r) => x + r.reps * r.distancia_m, 0), 0);
  }
  const r = { ...emptyResult(), ...(raw.resultado || {}) };
  r.tiempos = { ...(r.tiempos || {}) };
  // Compatibilidad con el formato del coach: tiempos_principal → primera serie cronometrada.
  if (Array.isArray(raw.resultado?.tiempos_principal) && raw.resultado.tiempos_principal.length) {
    const ts = timedSeries(s);
    if (ts.length && !r.tiempos[ts[0].key]?.length) r.tiempos[ts[0].key] = raw.resultado.tiempos_principal.map(String);
  }
  delete r.tiempos_principal;
  if (r.completada == null) r.completada = false;
  s.resultado = r;
  return s;
}

/** Sesión en el formato de intercambio con el coach (sin id interno). */
export function exportSession(s) {
  const { id, ...rest } = s;
  const ts = timedSeries(s);
  const resultado = { ...s.resultado };
  if (ts.length) resultado.tiempos_principal = s.resultado.tiempos?.[ts[0].key] || [];
  return { ...rest, resultado };
}

/** Parsea texto pegado: acepta un objeto, un array, o JSON dentro de ```bloques```. */
export function parsePasted(text) {
  let t = text.trim();
  const fence = t.match(/```(?:json)?\s*([\s\S]*?)```/);
  if (fence) t = fence[1].trim();
  if (!t.startsWith('{') && !t.startsWith('[')) {
    const i = Math.min(...['{', '['].map((c) => (t.indexOf(c) === -1 ? Infinity : t.indexOf(c))));
    if (i !== Infinity) t = t.slice(i);
  }
  const data = JSON.parse(t);
  const arr = Array.isArray(data) ? data : data.sesiones ? data.sesiones : [data];
  const problems = [];
  arr.forEach((d, i) => {
    if (!d.bloques) problems.push(`Sesión ${i + 1}: falta "bloques"`);
    if (d.fecha && !/^\d{4}-\d{2}-\d{2}$/.test(d.fecha)) problems.push(`Sesión ${i + 1}: la fecha debe ser AAAA-MM-DD`);
    toArr(d.bloques).forEach((b, bi) =>
      toArr(b.series).forEach((s, si) => {
        if (!s.distancia_m) problems.push(`Sesión ${i + 1}, ${b.nombre || 'bloque ' + (bi + 1)}, serie ${si + 1}: falta distancia_m`);
        toArr(s.ritmo_objetivo_100m).forEach((p) => {
          if (parseTime(p) == null) problems.push(`Ritmo no válido: "${p}"`);
        });
      })
    );
  });
  return { sessions: arr.map(normalizeSession), problems };
}
