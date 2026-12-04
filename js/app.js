// App principal: router por hash y vistas.
import * as store from './store.js';
import {
  esc, fmtShort, fmtLong, fmtTime, parseTime, todayISO, addDays, mondayOf, daysBetween, uid, fmtNum,
  copyText, MESES_LARGOS, parseDate, fmtDayName,
} from './util.js';
import {
  computeZones, latestCss, cssFromTest, seriesPace, repTarget, buildWeeks, weekFor, WEEK_TYPES,
  PROGRESION, pasoLabel, plannedLongSeries, timedSeries, mainSet, mainPace, sessionDistance, isDone,
} from './plan.js';
import { lineChart, barChart } from './charts.js';
import { EJERCICIOS, byId, drillsForSerie, coachExplanation, GLOSARIO, RPE_ESCALA, ZONA_SENSACION } from './drills.js';

const app = document.getElementById('app');
const S = () => store.getState();

const TIPOS_SESION = {
  tecnica: 'Técnica',
  resistencia: 'Resistencia',
  umbral: 'Umbral',
  aguas_abiertas: 'Aguas abiertas',
  descarga: 'Suave / descarga',
  test: 'Test CSS',
  otra: 'Otra',
};
const tipoLabel = (t) => TIPOS_SESION[t] || t || 'Sesión';
const HOMBRO = ['Nada', 'Leve', 'Moderada', 'Fuerte'];
const ZONE_COLORS = { Z1: 'var(--z1)', Z2: 'var(--z2)', Z3: 'var(--z3)', Z4: 'var(--z4)', Z5: 'var(--z5)' };

// ---------- Helpers de UI ----------

function toast(msg) {
  const t = document.getElementById('toast');
  t.textContent = msg;
  t.classList.add('show');
  clearTimeout(toast._t);
  toast._t = setTimeout(() => t.classList.remove('show'), 2200);
}

function currentZones(date) {
  const c = latestCss(S(), date);
  return c ? computeZones(c.css) : null;
}

const sortedSessions = () => [...S().sessions].sort((a, b) => (a.fecha || '').localeCompare(b.fecha || ''));
const findSession = (id) => S().sessions.find((s) => s.id === id);

function weekChip(tipo) {
  return `<span class="chip ${tipo}"><span class="dot"></span>${esc(WEEK_TYPES[tipo]?.label || tipo)}</span>`;
}

function materialChips(mat) {
  return mat.map((m) => `<span class="chip">${esc(m)}</span>`).join('');
}

function sessionMeta(s) {
  const parts = [];
  if (s.distancia_total_m) parts.push(`${fmtNum(s.distancia_total_m)} m`);
  if (s.duracion_estimada_min) parts.push(`${s.duracion_estimada_min} min`);
  parts.push(tipoLabel(s.tipo_sesion));
  if (s.origen) parts.push(s.origen);
  return parts.join(' · ');
}

function sessionCard(s, { today = false } = {}) {
  const done = isDone(s);
  const mp = mainPace(s);
  return `
  <div class="card session-card ${today ? 'today' : ''}">
    <div class="row between">
      <div class="muted small">${s.fecha ? esc(fmtLong(s.fecha)) : 'Sin fecha'}</div>
      ${done ? '<span class="chip done">✓ Hecha</span>' : ''}
    </div>
    <h3 style="margin-top:4px">${esc(s.titulo)}</h3>
    <div class="meta">${esc(sessionMeta(s))}</div>
    ${s.material.length ? `<div class="chips">${materialChips(s.material)}</div>` : ''}
    ${mp ? `<div class="muted small" style="margin-top:8px">Principal: <b class="num" style="color:var(--text)">${fmtTime(mp.pace)}/100</b> de media</div>` : ''}
    <div class="btn-row">
      <a class="btn primary" href="#/piscina/${s.id}">Modo piscina</a>
      <a class="btn" href="#/sesion/${s.id}">Ver detalle</a>
      <a class="btn" href="#/registrar/${s.id}">${done ? 'Editar registro' : 'Registrar'}</a>
    </div>
  </div>`;
}

/** Explicación completa de cómo hacer una serie: la del coach y la de la guía. */
function howtoHtml(serie, bloque, { big = false } = {}) {
  const coach = coachExplanation(serie);
  const drills = drillsForSerie(serie, bloque);
  if (!coach && !drills.length) return '';
  const list = (items, tag = 'ol') => (items.length ? `<${tag} class="steps">${items.map((x) => `<li>${esc(x)}</li>`).join('')}</${tag}>` : '');
  const errs = (items) =>
    items.length ? `<div class="h-label">Errores típicos</div><ul class="errs">${items.map(([e, c]) => `<li><b>${esc(e)}</b>${c ? `<br><span>→ ${esc(c)}</span>` : ''}</li>`).join('')}</ul>` : '';
  const claves = (items) => (items.length ? `<div class="h-label">Claves</div><div class="chips">${items.map((c) => `<span class="chip key">${esc(c)}</span>`).join('')}</div>` : '');
  let html = '';
  if (coach) {
    html += `<div class="drill coach"><div class="drill-name">Indicaciones del coach</div>
      ${coach.objetivo ? `<p><b>Para qué:</b> ${esc(coach.objetivo)}</p>` : ''}
      ${coach.como_se_hace.length ? `<div class="h-label">Cómo se hace</div>${list(coach.como_se_hace)}` : ''}
      ${claves(coach.claves)}${errs(coach.errores)}
      ${coach.notas ? `<p class="muted">${esc(coach.notas)}</p>` : ''}</div>`;
  }
  for (const d of drills) {
    html += `<div class="drill"><div class="drill-name">${esc(d.nombre)}</div>
      <p><b>Para qué:</b> ${esc(d.para_que)}</p>
      <div class="h-label">Cómo se hace</div>${list(d.como_se_hace)}
      ${claves(d.claves)}${errs(d.errores)}
      ${d.extra ? `<p class="muted">${esc(d.extra)}</p>` : ''}
      ${d.seguridad ? `<div class="notice">⚠️ ${esc(d.seguridad)}</div>` : ''}
      ${big ? '' : `<a class="small" href="#/guia/${d.id}">Abrir en la guía ›</a>`}</div>`;
  }
  return html;
}

/** La clave más importante de la serie, para tenerla a la vista. */
function mainCue(serie, bloque) {
  const coach = coachExplanation(serie);
  if (coach?.claves.length) return coach.claves[0];
  const d = drillsForSerie(serie, bloque)[0];
  return d?.claves?.[0] || '';
}

function serieHtml(serie, zones, { timed = false, bloque = null } = {}) {
  const pace = seriesPace(serie, zones);
  const target = repTarget(serie, pace);
  const zid = (String(serie.zona).match(/Z[1-5]/) || [])[0];
  const chips = [];
  if (serie.zona || pace) {
    chips.push(`<span class="chip zone" style="--z:${ZONE_COLORS[zid] || 'var(--axis)'}">${esc(serie.zona || 'Ritmo')}${pace ? ` · ${esc(pace.label)}/100` : ''}</span>`);
  }
  if (target && serie.distancia_m >= 100) chips.push(`<span class="chip">⏱ ${esc(target)} cada ${serie.distancia_m}</span>`);
  if (serie.descanso_s) chips.push(`<span class="chip">Descanso ${serie.descanso_s}"</span>`);
  if (serie.rpe) chips.push(`<span class="chip">RPE ${esc(serie.rpe)}</span>`);
  chips.push(...serie.material.map((m) => `<span class="chip">${esc(m)}</span>`));
  return `
  <div class="serie ${timed ? 'timed' : ''}">
    <div class="reps">${serie.reps > 1 ? `${serie.reps} × ${serie.distancia_m}` : serie.distancia_m} <small>m${serie.reps > 1 ? ` · total ${serie.reps * serie.distancia_m}` : ''}</small></div>
    ${serie.descripcion ? `<div class="desc">${esc(serie.descripcion)}</div>` : ''}
    ${chips.length ? `<div class="chips">${chips.join('')}</div>` : ''}
    ${timed ? '<div class="muted small" style="margin-top:8px">⏱ Apunta el tiempo de cada repetición</div>' : ''}
    ${(() => {
      const how = howtoHtml(serie, bloque);
      if (!how) return '';
      const names = [coachExplanation(serie) ? 'Indicaciones del coach' : null, ...drillsForSerie(serie, bloque).map((d) => d.nombre)].filter(Boolean);
      const cue = mainCue(serie, bloque);
      return `${cue ? `<div class="cue">💡 ${esc(cue)}</div>` : ''}
      <details class="howto"><summary>📖 Cómo se hace <span class="muted small">· ${esc(names.join(' · '))}</span></summary>${how}</details>`;
    })()}
  </div>`;
}

function download(filename, text) {
  const blob = new Blob([text], { type: 'application/json' });
  const file = new File([blob], filename, { type: 'application/json' });
  if (navigator.canShare && navigator.canShare({ files: [file] }) && /iPhone|iPad/.test(navigator.userAgent)) {
    navigator.share({ files: [file], title: filename }).catch(() => {});
    return;
  }
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  setTimeout(() => {
    URL.revokeObjectURL(a.href);
    a.remove();
  }, 500);
}

function resultSummary(s) {
  const r = s.resultado;
  const lines = [`Sesión ${fmtLong(s.fecha || todayISO())} – ${s.titulo} (${fmtNum(sessionDistance(s))} m)`];
  for (const t of timedSeries(s)) {
    const times = (r.tiempos?.[t.key] || []).filter(Boolean);
    if (!times.length) continue;
    const secs = times.map(parseTime).filter((x) => x > 0);
    const avg = secs.length ? (secs.reduce((a, b) => a + b, 0) / (secs.length * t.serie.distancia_m)) * 100 : null;
    const pace = seriesPace(t.serie, currentZones(s.fecha));
    lines.push(
      `${t.bloque.nombre} ${t.serie.reps}x${t.serie.distancia_m}: ${times.join(', ')}` +
        (avg ? ` → media ${fmtTime(avg)}/100` : '') +
        (pace ? ` (objetivo ${pace.label}/100)` : '')
    );
  }
  if (r.brazadas_por_largo) lines.push(`Brazadas por largo: ${r.brazadas_por_largo}`);
  if (r.rpe_global) lines.push(`RPE global: ${r.rpe_global}/10`);
  lines.push(`Hombro: ${HOMBRO[r.hombro || 0]}${r.molestias ? ` – ${r.molestias}` : ''}`);
  if (r.sensaciones) lines.push(`Sensaciones: ${r.sensaciones}`);
  if (r.notas) lines.push(`Notas: ${r.notas}`);
  if (r.distancia_real_m && Number(r.distancia_real_m) !== s.distancia_total_m) lines.push(`Distancia real: ${r.distancia_real_m} m (planificada ${s.distancia_total_m} m)`);
  return lines.join('\n');
}

// ---------- Envío al Apple Watch (app nativa) ----------

/** Sesión mínima para la app nativa (iOS corta las URL de más de 2047 caracteres). */
function watchPayload(s) {
  const zones = currentZones(s.fecha);
  const out = {
    id: s.id,
    fecha: s.fecha,
    titulo: s.titulo,
    tipo_sesion: s.tipo_sesion,
    distancia_total_m: s.distancia_total_m,
    duracion_estimada_min: s.duracion_estimada_min || undefined,
    material: s.material,
    bloques: s.bloques.map((b) => ({
      nombre: b.nombre,
      series: b.series.map((x) => {
        const o = { reps: x.reps, distancia_m: x.distancia_m, descripcion: x.descripcion };
        if (x.descanso_s) o.descanso_s = x.descanso_s;
        if (x.material?.length) o.material = x.material;
        let ritmo = x.ritmo_objetivo_100m;
        if (!ritmo?.length && (x.registrar_tiempos || x.distancia_m >= 200)) {
          const p = seriesPace(x, zones);
          if (p && p.fast != null && p.slow != null) ritmo = [fmtTime(p.fast), fmtTime(p.slow)];
        }
        if (ritmo?.length) o.ritmo_objetivo_100m = ritmo;
        return o;
      }),
    })),
  };
  return out;
}

function base64url(bytes) {
  let bin = '';
  for (let i = 0; i < bytes.length; i++) bin += String.fromCharCode(bytes[i]);
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

const MAX_URL = 2000;

/** Enlace que abre la app nativa con la sesión: comprimido si se puede; si no cabe, por portapapeles. */
export async function watchURL(s) {
  const json = JSON.stringify(watchPayload(s));
  let url;
  if (typeof CompressionStream !== 'undefined') {
    const stream = new Blob([json]).stream().pipeThrough(new CompressionStream('deflate-raw'));
    const bytes = new Uint8Array(await new Response(stream).arrayBuffer());
    url = `natacion703://importar?z=${base64url(bytes)}`;
  } else {
    url = `natacion703://importar?d=${base64url(new TextEncoder().encode(json))}`;
  }
  return url.length <= MAX_URL ? url : 'natacion703://importar?portapapeles=1';
}

// ---------- Vistas ----------

function viewHoy() {
  const st = S();
  const today = todayISO();
  const weeks = buildWeeks(st);
  const w = weekFor(weeks, today);
  const planned = plannedLongSeries(weeks);
  const toRace = daysBetween(today, st.config.raceDate);
  const toBase = daysBetween(today, st.config.baseEnd);
  const sessions = sortedSessions();
  const todays = sessions.filter((s) => s.fecha === today);
  const next = sessions.find((s) => s.fecha > today && !isDone(s));
  const pendingPast = sessions.filter((s) => s.fecha && s.fecha < today && !isDone(s) && s.fecha >= addDays(today, -10));
  const css = latestCss(st);
  const zones = css ? computeZones(css.css) : null;

  let weekHtml = '';
  if (w) {
    const inWeek = sessions.filter((s) => s.fecha >= w.mon && s.fecha <= w.sun);
    const done = inWeek.filter(isDone).length;
    const goal = WEEK_TYPES[w.tipo]?.objetivo ?? 0;
    const dots = Array.from({ length: Math.max(goal, done) }, (_, i) => `<span class="${i < done ? 'on' : ''}"></span>`).join('');
    const pB = planned.get(w.mon);
    weekHtml = `
    <div class="card">
      <div class="row between">
        <div><div class="muted small">Semana ${w.index + 1} · ${fmtShort(w.mon)} – ${fmtShort(w.sun)}</div>
        <div style="margin-top:6px" class="row wrap">${weekChip(w.tipo)}<span class="chip">${w.fase === 'base' ? 'Plan base' : w.fase === 'especifica' ? 'Preparación específica' : 'Semana de carrera'}</span></div></div>
        <div style="text-align:right"><div class="progress-dots">${dots}</div><div class="muted small" style="margin-top:4px">${done}/${goal} sesiones</div></div>
      </div>
      ${pB ? `<div style="margin-top:10px">Serie larga prevista (sesión B): <b>${esc(pasoLabel(pB.paso))}</b> <span class="muted">a Z2</span></div>` : ''}
    </div>`;
  }

  app.innerHTML = `
  <div class="hero">
    <div class="card"><div class="big num">${toRace}</div><div class="muted">días para ${esc(st.config.raceName.replace('Ironman ', ''))}</div></div>
    <div class="card"><div class="mid num">${toBase > 0 ? toBase : '✓'}</div><div class="muted small">${toBase > 0 ? 'días a fin del plan base (6 jun)' : 'Plan base terminado'}</div>
      ${css ? `<div style="margin-top:10px"><span class="muted small">CSS</span> <b class="num">${fmtTime(css.css)}</b><span class="muted small">/100</span></div>` : ''}</div>
  </div>
  ${weekHtml}
  <h2>${todays.length ? 'Hoy toca' : 'Hoy no hay sesión'}</h2>
  ${todays.map((s) => sessionCard(s, { today: true })).join('')}
  ${!todays.length ? `<div class="card"><div class="muted">${next ? `Próxima: <b style="color:var(--text)">${esc(fmtLong(next.fecha))}</b>` : 'No hay próximas sesiones planificadas.'}</div>
    <div class="btn-row"><a class="btn" href="#/importar">Pegar sesión del coach</a><a class="btn" href="#/nueva">Añadir sesión</a></div></div>` : ''}
  ${pendingPast.length ? `<h2>Pendiente de registrar</h2>${pendingPast.map((s) => `<a class="card tight row between" style="text-decoration:none;color:inherit" href="#/registrar/${s.id}"><div><div class="muted small">${esc(fmtLong(s.fecha))}</div><b>${esc(s.titulo)}</b></div><span class="chip warn">Registrar ›</span></a>`).join('')}` : ''}
  ${next && todays.length ? `<h2>Próxima sesión</h2>${sessionCard(next)}` : next ? sessionCard(next) : ''}
  ${zones ? `<h2>Tus zonas</h2>${zonesTable(zones)}` : ''}
  `;
}

function zonesTable(zones) {
  return `<div class="card tight"><table>
    <tr><th>Zona</th><th>Uso</th><th class="num">/100 m</th></tr>
    ${zones.map((z) => `<tr><td><span class="dot" style="background:${ZONE_COLORS[z.id]};margin-right:6px"></span><b>${z.id}</b></td><td>${esc(z.uso)}<div class="muted small">${esc(z.rel)}</div></td><td class="num"><b>${esc(z.label)}</b></td></tr>`).join('')}
  </table></div>`;
}

function viewSesion(id) {
  const s = findSession(id);
  if (!s) return notFound();
  const zones = currentZones(s.fecha);
  const timedKeys = new Set(timedSeries(s).map((t) => t.key));
  const r = s.resultado;
  app.innerHTML = `
  <div class="page-head"><a class="back" href="#/sesiones" aria-label="Volver">‹</a><div class="grow"><div class="muted small">${s.fecha ? esc(fmtLong(s.fecha)) : 'Plantilla / sin fecha'}</div><h1>${esc(s.titulo)}</h1></div></div>
  <div class="muted">${esc(sessionMeta(s))}</div>
  ${s.material.length ? `<div class="chips">${materialChips(s.material)}</div>` : ''}
  <div class="btn-row">
    <a class="btn primary" href="#/piscina/${s.id}">Modo piscina</a>
    <a class="btn" href="#/registrar/${s.id}">${isDone(s) ? 'Editar registro' : 'Registrar'}</a>
    <button class="btn" data-action="send-watch" data-id="${s.id}">⌚ Enviar al reloj</button>
  </div>
  <p class="muted small" style="margin:10px 2px 0">Toca «📖 Cómo se hace» en cada serie para ver la explicación paso a paso. ¿Dudas con los términos? <a href="#/guia">Cómo leer una sesión</a></p>
  ${s.notas_coach ? `<div class="card"><div class="muted small">Notas del coach</div>${esc(s.notas_coach)}</div>` : ''}
  ${s.bloques
    .map(
      (b, bi) => `<div class="block"><div class="block-title">${bi + 1}. ${esc(b.nombre)} · ${b.series.reduce((a, x) => a + x.reps * x.distancia_m, 0)} m</div>
      ${b.objetivo ? `<div class="block-goal">🎯 ${esc(b.objetivo)}</div>` : ''}
      ${b.series.map((x, si) => serieHtml(x, zones, { timed: timedKeys.has(`${bi}.${si}`), bloque: b })).join('')}</div>`
    )
    .join('')}
  ${s.apple_watch.length ? `<details class="card"><summary>Versión para Apple Watch</summary><ol class="watch-steps">${s.apple_watch.map((x) => `<li>${esc(x)}</li>`).join('')}</ol></details>` : ''}
  ${isDone(s) ? `<h2>Resultado</h2><div class="card"><pre class="code" style="background:none;padding:0;font-size:14px;font-family:inherit">${esc(resultSummary(s))}</pre></div>` : ''}
  <h2>Más acciones</h2>
  <div class="btn-row">
    ${isDone(s) ? `<button class="btn" data-action="copy-summary" data-id="${s.id}">Copiar resumen para el coach</button>` : ''}
    <button class="btn" data-action="copy-json" data-id="${s.id}">Copiar JSON</button>
    <button class="btn" data-action="save-template" data-id="${s.id}">Guardar como plantilla</button>
    <a class="btn" href="#/editar/${s.id}">Editar (JSON)</a>
  </div>
  <div class="card tight" style="margin-top:12px">
    <label class="field" style="margin:0"><span>Mover / duplicar a otra fecha</span>
      <div class="row"><input type="date" id="dup-date" value="${s.fecha || todayISO()}"><button class="btn small" data-action="move" data-id="${s.id}">Mover</button><button class="btn small" data-action="duplicate" data-id="${s.id}">Duplicar</button></div>
    </label>
  </div>
  <div class="btn-row"><button class="btn danger" data-action="delete-session" data-id="${s.id}">Borrar sesión</button></div>
  `;
  void r;
}

// ---------- Modo piscina ----------

let pool = { id: null, i: 0, timer: null, wake: null };

function poolSteps(s) {
  const steps = [];
  s.bloques.forEach((b, bi) => b.series.forEach((x, si) => steps.push({ b, x, bi, si })));
  return steps;
}

async function requestWake() {
  try {
    if ('wakeLock' in navigator && !pool.wake) {
      pool.wake = await navigator.wakeLock.request('screen');
      pool.wake.addEventListener('release', () => (pool.wake = null));
    }
  } catch {
    /* no soportado */
  }
}

function releasePool() {
  clearInterval(pool.timer);
  pool.timer = null;
  pool.wake?.release?.();
  pool.wake = null;
  document.body.classList.remove('pool');
}

function viewPiscina(id) {
  const s = findSession(id);
  if (!s) return notFound();
  if (pool.id !== id) pool = { ...pool, id, i: 0 };
  document.body.classList.add('pool');
  requestWake();
  const steps = poolSteps(s);
  const zones = currentZones(s.fecha);
  const timedKeys = new Set(timedSeries(s).map((t) => t.key));
  const i = Math.min(pool.i, steps.length - 1);
  const { b, x, bi, si } = steps[i];
  const pace = seriesPace(x, zones);
  const target = repTarget(x, pace);
  const nextStep = steps[i + 1];
  const facts = [];
  if (pace) facts.push(['Ritmo /100', pace.label]);
  if (target && x.distancia_m >= 100) facts.push([`Cada ${x.distancia_m}`, target]);
  facts.push(['Descanso', x.descanso_s ? `${x.descanso_s}"` : '—']);
  if (x.material.length) facts.push(['Material', x.material.join(', ')]);
  if (x.rpe) facts.push(['RPE', x.rpe]);
  if (x.zona && !pace) facts.push(['Zona', x.zona]);
  const last = i === steps.length - 1;

  app.innerHTML = `
  <div class="pool-wrap">
    <div class="pool-top"><span class="num">${i + 1} / ${steps.length}</span><span>${esc(s.titulo)}</span><a class="x" href="#/sesion/${s.id}" aria-label="Salir">×</a></div>
    <div class="pool-bar"><div style="width:${((i + 1) / steps.length) * 100}%"></div></div>
    <div class="pool-body" id="pool-body">
      <div class="pool-block">${esc(b.nombre)}${x.zona ? ` · ${esc(x.zona)}` : ''}</div>
      <div class="pool-reps">${x.reps > 1 ? `${x.reps}×${x.distancia_m}` : `${x.distancia_m}`}<small> m</small></div>
      ${x.descripcion ? `<div class="pool-desc">${esc(x.descripcion)}</div>` : ''}
      <div class="pool-facts">${facts.map(([k, v]) => `<div class="pool-fact"><div class="k">${esc(k)}</div><div class="v">${esc(v)}</div></div>`).join('')}</div>
      ${mainCue(x, b) ? `<div class="pool-cue">💡 ${esc(mainCue(x, b))}</div>` : ''}
      ${timedKeys.has(`${bi}.${si}`) ? '<div class="pool-next">⏱ Mira el reloj al terminar cada repetición</div>' : ''}
      ${howtoHtml(x, b) ? '<button class="btn block pool-how" data-action="pool-how">📖 Cómo se hace</button>' : ''}
      <div id="pool-timer" class="pool-timer" style="display:none"></div>
      ${nextStep ? `<div class="pool-next">Después: ${esc(nextStep.b.nombre)} · ${nextStep.x.reps > 1 ? `${nextStep.x.reps}×${nextStep.x.distancia_m}` : nextStep.x.distancia_m} m</div>` : '<div class="pool-next">Última serie 💪</div>'}
    </div>
    <div class="pool-overlay" id="pool-overlay" hidden>
      <div class="pool-overlay-inner">
        <div class="pool-block">${esc(b.nombre)} · ${x.reps > 1 ? `${x.reps}×${x.distancia_m}` : x.distancia_m} m</div>
        ${x.descripcion ? `<div class="pool-desc" style="margin:8px 0 4px">${esc(x.descripcion)}</div>` : ''}
        ${howtoHtml(x, b, { big: true })}
      </div>
      <button class="btn primary block pool-close" data-action="pool-how-close">Volver a la serie</button>
    </div>
    <div class="pool-nav">
      <button class="btn" data-action="pool-prev" aria-label="Serie anterior" ${i === 0 ? 'disabled' : ''}>‹</button>
      ${x.descanso_s ? `<button class="btn" data-action="pool-rest" data-s="${x.descanso_s}">⏱ ${x.descanso_s}"</button>` : '<span></span>'}
      ${last ? `<a class="btn primary" href="#/registrar/${s.id}">Registrar ›</a>` : '<button class="btn primary" data-action="pool-next">Siguiente ›</button>'}
    </div>
  </div>`;

  // Deslizar para cambiar de serie
  const body = document.getElementById('pool-body');
  let x0 = null;
  body.addEventListener('touchstart', (e) => (x0 = e.touches[0].clientX), { passive: true });
  body.addEventListener('touchend', (e) => {
    if (x0 == null) return;
    const dx = e.changedTouches[0].clientX - x0;
    if (Math.abs(dx) > 60) poolMove(dx < 0 ? 1 : -1);
    x0 = null;
  });
}

function poolMove(d) {
  const s = findSession(pool.id);
  if (!s) return;
  const n = poolSteps(s).length;
  pool.i = Math.max(0, Math.min(n - 1, pool.i + d));
  clearInterval(pool.timer);
  pool.timer = null;
  viewPiscina(pool.id);
}

function poolRest(secs) {
  const el = document.getElementById('pool-timer');
  clearInterval(pool.timer);
  let left = secs;
  el.style.display = '';
  el.textContent = left;
  pool.timer = setInterval(() => {
    left -= 1;
    el.textContent = left > 0 ? left : '¡Sal!';
    if (left <= 0) {
      clearInterval(pool.timer);
      pool.timer = null;
      navigator.vibrate?.(300);
      setTimeout(() => (el.style.display = 'none'), 2500);
    }
  }, 1000);
}

// ---------- Registro ----------

function viewRegistrar(id) {
  const s = findSession(id);
  if (!s) return notFound();
  const r = s.resultado;
  const ts = timedSeries(s);
  const zones = currentZones(s.fecha);
  app.innerHTML = `
  <div class="page-head"><a class="back" href="#/sesion/${s.id}" aria-label="Volver">‹</a><div class="grow"><div class="muted small">${s.fecha ? esc(fmtLong(s.fecha)) : ''}</div><h1>Registrar</h1></div></div>
  <div class="muted">${esc(s.titulo)}</div>
  <form id="reg-form" autocomplete="off">
    ${ts
      .map((t) => {
        const pace = seriesPace(t.serie, zones);
        const vals = r.tiempos?.[t.key] || [];
        return `<div class="card">
        <div class="row between"><h3>${esc(t.bloque.nombre)}: ${t.serie.reps}×${t.serie.distancia_m}</h3>${pace ? `<span class="chip">${esc(pace.label)}/100</span>` : ''}</div>
        <div class="muted small" style="margin:4px 0 10px">Tiempo de cada repetición (m:ss). Puedes escribir 658 o 6.58 para 6:58.</div>
        <div class="times-grid">${Array.from({ length: t.serie.reps }, (_, k) => `<input inputmode="decimal" data-key="${t.key}" data-k="${k}" data-dist="${t.serie.distancia_m}" placeholder="#${k + 1}" value="${esc(vals[k] || '')}" aria-label="Repetición ${k + 1}">`).join('')}</div>
        <div class="live num" id="live-${t.key.replace('.', '-')}"></div>
      </div>`;
      })
      .join('')}
    <div class="card">
      <div class="grid2">
        <label class="field" style="margin:0"><span>Brazadas / largo</span><input type="number" inputmode="numeric" name="brazadas" min="5" max="60" value="${r.brazadas_por_largo ?? ''}"></label>
        <label class="field" style="margin:0"><span>Metros nadados</span><input type="number" inputmode="numeric" name="distancia" step="25" value="${r.distancia_real_m ?? sessionDistance(s)}"></label>
      </div>
      <div class="field"><span class="muted small">Esfuerzo percibido global (RPE)</span>
        <div class="seg" data-seg="rpe" style="margin-top:6px">${Array.from({ length: 10 }, (_, k) => `<button type="button" data-v="${k + 1}" class="${r.rpe_global === k + 1 ? 'on' : ''}">${k + 1}</button>`).join('')}</div>
      </div>
      <div class="field"><span class="muted small">Molestias en el hombro</span>
        <div class="seg" data-seg="hombro" style="margin-top:6px">${HOMBRO.map((h, k) => `<button type="button" data-v="${k}" class="${(r.hombro || 0) === k ? 'on' : ''}">${h}</button>`).join('')}</div>
      </div>
      <label class="field"><span>Molestias (dónde, cuándo: ¿con palas?)</span><input name="molestias" value="${esc(r.molestias)}"></label>
      <label class="field"><span>Sensaciones</span><textarea name="sensaciones">${esc(r.sensaciones)}</textarea></label>
      <label class="field"><span>Notas</span><textarea name="notas">${esc(r.notas)}</textarea></label>
    </div>
    <button class="btn primary block" type="submit">Guardar y marcar como hecha</button>
    ${isDone(s) ? `<div class="btn-row"><button class="btn ghost" type="button" data-action="undo-done" data-id="${s.id}">Marcar como no hecha</button></div>` : ''}
  </form>`;

  const segVals = { rpe: r.rpe_global, hombro: r.hombro || 0 };
  app.querySelectorAll('.seg').forEach((seg) =>
    seg.addEventListener('click', (e) => {
      const b = e.target.closest('button');
      if (!b) return;
      seg.querySelectorAll('button').forEach((x) => x.classList.toggle('on', x === b));
      segVals[seg.dataset.seg] = Number(b.dataset.v);
    })
  );

  const updateLive = (key) => {
    const inputs = [...app.querySelectorAll(`input[data-key="${key}"]`)];
    const dist = Number(inputs[0]?.dataset.dist || 0);
    const secs = inputs.map((i) => parseTime(i.value));
    inputs.forEach((i, k) => (i.style.borderColor = i.value && !(secs[k] > 0) ? 'var(--critical)' : ''));
    const ok = secs.filter((x) => x > 0);
    const live = document.getElementById(`live-${key.replace('.', '-')}`);
    if (!live) return;
    if (!ok.length) return (live.textContent = '');
    const avg = (ok.reduce((a, b) => a + b, 0) / (ok.length * dist)) * 100;
    const spread = ok.length > 1 ? Math.max(...ok) - Math.min(...ok) : 0;
    live.innerHTML = `Media: <b>${fmtTime(avg)}/100</b> · ${ok.map((x) => fmtTime(x)).join(' · ')}${ok.length > 1 ? ` <span class="muted small">(dif. ${Math.round(spread)} s)</span>` : ''}`;
  };
  ts.forEach((t) => updateLive(t.key));
  document.getElementById('reg-form').addEventListener('input', (e) => {
    if (e.target.dataset?.key) updateLive(e.target.dataset.key);
  });

  document.getElementById('reg-form').addEventListener('submit', (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    const tiempos = {};
    app.querySelectorAll('input[data-key]').forEach((inp) => {
      const k = inp.dataset.key;
      tiempos[k] = tiempos[k] || [];
      const sec = parseTime(inp.value);
      tiempos[k][Number(inp.dataset.k)] = sec > 0 ? fmtTime(sec, { decimals: sec % 1 !== 0 }) : '';
    });
    for (const k of Object.keys(tiempos)) {
      while (tiempos[k].length && !tiempos[k][tiempos[k].length - 1]) tiempos[k].pop();
    }
    store.update(() => {
      Object.assign(s.resultado, {
        completada: true,
        tiempos,
        brazadas_por_largo: fd.get('brazadas') ? Number(fd.get('brazadas')) : null,
        distancia_real_m: fd.get('distancia') ? Number(fd.get('distancia')) : null,
        rpe_global: segVals.rpe || null,
        hombro: segVals.hombro || 0,
        molestias: fd.get('molestias').trim(),
        sensaciones: fd.get('sensaciones').trim(),
        notas: fd.get('notas').trim(),
        registrado_el: new Date().toISOString(),
      });
    });
    toast('Sesión registrada ✓');
    location.hash = `#/sesion/${s.id}`;
  });
}

// ---------- Calendario ----------

function viewCalendario() {
  const st = S();
  const today = todayISO();
  const weeks = buildWeeks(st);
  const planned = plannedLongSeries(weeks);
  const sessions = sortedSessions();
  const tests = st.cssTests;
  let html = `
  <h1>Calendario</h1>
  <div class="hero" style="margin-top:12px">
    <div class="card"><div class="big num">${daysBetween(today, st.config.raceDate)}</div><div class="muted small">días para la carrera · ${fmtShort(st.config.raceDate)} 2027</div></div>
    <div class="card"><div class="mid num">${Math.max(0, daysBetween(today, st.config.baseEnd))}</div><div class="muted small">días a fin del plan base · ${fmtShort(st.config.baseEnd)}</div></div>
  </div>
  <div class="legend" style="margin-top:12px">
    ${Object.keys(WEEK_TYPES).map((t) => `<span><span class="key dot" style="background:var(--${t})"></span>${WEEK_TYPES[t].label}</span>`).join('')}
  </div>
  <p class="muted small">Toca el tipo de semana para cambiarlo. El ciclo 2 carga + 1 descarga se recalcula a partir de cada cambio.</p>`;
  let month = '';
  let baseShown = false;
  for (const w of weeks) {
    const m = parseDate(w.mon).getMonth();
    const key = `${parseDate(w.mon).getFullYear()}-${m}`;
    if (key !== month) {
      month = key;
      html += `<div class="month-title">${MESES_LARGOS[m]} ${parseDate(w.mon).getFullYear()}</div>`;
    }
    if (!baseShown && w.fase === 'especifica') {
      baseShown = true;
      html += `<div class="milestone">🏁 ${fmtShort(st.config.baseEnd)}: fin del plan base → empieza la preparación específica</div>`;
    }
    const inWeek = sessions.filter((s) => s.fecha >= w.mon && s.fecha <= w.sun);
    const testsW = tests.filter((t) => t.fecha >= w.mon && t.fecha <= w.sun);
    const done = inWeek.filter(isDone).length;
    const goal = WEEK_TYPES[w.tipo]?.objetivo ?? 0;
    const pB = planned.get(w.mon);
    const isCur = today >= w.mon && today <= w.sun;
    html += `
    <div class="week ${isCur ? 'current' : ''} ${w.sun < today ? 'past' : ''}" ${isCur ? 'id="current-week"' : ''}>
      <div class="bar" style="background:var(--${w.tipo})"></div>
      <div class="grow">
        <div class="row between">
          <div class="dates num">${fmtShort(w.mon)} – ${fmtShort(w.sun)} <span class="muted small">· S${w.index + 1}</span></div>
          <select data-week="${w.mon}" aria-label="Tipo de semana">
            ${Object.keys(WEEK_TYPES).map((t) => `<option value="${t}" ${t === w.tipo ? 'selected' : ''}>${WEEK_TYPES[t].label}${w.manual && t === w.tipo ? ' ✎' : ''}</option>`).join('')}
            ${w.manual ? '<option value="__auto">Automático</option>' : ''}
          </select>
        </div>
        <div class="muted small">${done}/${goal} sesiones${pB ? ` · Serie larga: <b style="color:var(--text)">${esc(pasoLabel(pB.paso))}</b>` : ''}${w.fase === 'carrera' ? ' · 🏁 <b style="color:var(--text)">Ironman 70.3 Cascais (sáb 23 oct)</b>' : ''}</div>
        ${inWeek.length || testsW.length ? `<div class="sess">${testsW.map((t) => `<span class="chip warn">Test CSS ${fmtTime(cssFromTest(t.t400, t.t200))}</span>`).join('')}${inWeek.map((s) => `<a class="chip ${isDone(s) ? 'done' : ''}" href="#/sesion/${s.id}">${isDone(s) ? '✓ ' : ''}${esc(fmtDayName(s.fecha).slice(0, 3))} · ${esc(s.titulo)}</a>`).join('')}</div>` : ''}
      </div>
    </div>`;
  }
  app.innerHTML = html;
  document.getElementById('current-week')?.scrollIntoView({ block: 'center' });
  app.querySelectorAll('select[data-week]').forEach((sel) =>
    sel.addEventListener('change', () => {
      store.update((st2) => {
        if (sel.value === '__auto') delete st2.weekTypes[sel.dataset.week];
        else st2.weekTypes[sel.dataset.week] = sel.value;
      });
      const y = window.scrollY;
      viewCalendario();
      window.scrollTo(0, y);
    })
  );
}

// ---------- Sesiones ----------

function viewSesiones(tab = 'proximas') {
  const today = todayISO();
  const all = sortedSessions();
  const list = tab === 'hechas' ? all.filter(isDone).reverse() : all.filter((s) => !isDone(s) && (!s.fecha || s.fecha >= addDays(today, -14)));
  app.innerHTML = `
  <h1>Sesiones</h1>
  <div class="btn-row">
    <a class="btn primary" href="#/importar">Pegar sesión del coach</a>
    <a class="btn" href="#/nueva">Nueva / Stamina</a>
    <a class="btn" href="#/plantillas">Plantillas (${S().templates.length})</a>
    <a class="btn" href="#/guia">📖 Guía de ejercicios</a>
  </div>
  <div class="tabs" style="margin-top:16px">
    <a href="#/sesiones/proximas" class="${tab !== 'hechas' ? 'on' : ''}">Pendientes</a>
    <a href="#/sesiones/hechas" class="${tab === 'hechas' ? 'on' : ''}">Hechas (${all.filter(isDone).length})</a>
  </div>
  ${list.length ? list.map((s) => listRow(s)).join('') : `<div class="card muted">${tab === 'hechas' ? 'Aún no has registrado ninguna sesión.' : 'No hay sesiones pendientes. Pega la próxima del coach.'}</div>`}`;
}

function listRow(s) {
  const mp = mainPace(s);
  const late = !isDone(s) && s.fecha && s.fecha < todayISO();
  return `<a class="card tight row between" style="text-decoration:none;color:inherit" href="#/sesion/${s.id}">
    <div class="grow"><div class="muted small">${s.fecha ? esc(fmtLong(s.fecha)) : 'Sin fecha'}</div><b>${esc(s.titulo)}</b><div class="muted small">${esc(sessionMeta(s))}</div></div>
    <div style="text-align:right">${isDone(s) ? `<span class="chip done">✓</span>${mp ? `<div class="num small" style="margin-top:6px">${fmtTime(mp.pace)}/100</div>` : ''}` : late ? '<span class="chip warn">Sin registrar</span>' : '<span class="muted">›</span>'}</div>
  </a>`;
}

// ---------- Importar ----------

let importBuffer = null;

function viewImportar() {
  app.innerHTML = `
  <div class="page-head"><a class="back" href="#/sesiones" aria-label="Volver">‹</a><h1>Pegar sesión del coach</h1></div>
  <p class="muted">Pega el JSON que te da el coach (puede venir dentro de un bloque de código, o ser una lista de varias sesiones).</p>
  <textarea class="code" id="import-text" placeholder='{ "fecha": "2026-12-11", "titulo": "…", "bloques": [ … ] }'></textarea>
  <div class="btn-row">
    <button class="btn" data-action="paste-clipboard">Pegar del portapapeles</button>
    <button class="btn primary" data-action="import-parse">Revisar</button>
  </div>
  <div id="import-preview"></div>
  <p class="muted small" style="margin-top:20px">¿Qué formato pedir al coach? <a href="#/ajustes">Ajustes → Formato para el coach</a>.</p>`;
}

function renderImportPreview() {
  const box = document.getElementById('import-preview');
  if (!importBuffer) return (box.innerHTML = '');
  const { sessions, problems, error } = importBuffer;
  if (error) return (box.innerHTML = `<div class="notice error">No es un JSON válido: ${esc(error)}</div>`);
  box.innerHTML = `
  ${problems.length ? `<div class="notice">${problems.map(esc).join('<br>')}</div>` : ''}
  ${sessions
    .map(
      (s, i) => `<div class="card">
      <b>${esc(s.titulo)}</b><div class="muted small">${esc(sessionMeta(s))} · ${s.bloques.length} bloques</div>
      <label class="field"><span>Fecha</span><input type="date" data-imp-date="${i}" value="${s.fecha || todayISO()}"></label>
    </div>`
    )
    .join('')}
  <div class="btn-row">
    <button class="btn primary" data-action="import-save">Guardar ${sessions.length > 1 ? `${sessions.length} sesiones` : 'sesión'}</button>
    <button class="btn" data-action="import-template">Guardar como plantilla</button>
  </div>`;
}

// ---------- Nueva sesión / Stamina ----------

function viewNueva() {
  app.innerHTML = `
  <div class="page-head"><a class="back" href="#/sesiones" aria-label="Volver">‹</a><h1>Nueva sesión</h1></div>
  <p class="muted">Para sesiones de la app Stamina u otras sencillas. Las del coach, mejor pégalas como JSON.</p>
  <form id="new-form">
    <label class="field"><span>Fecha</span><input type="date" name="fecha" value="${todayISO()}" required></label>
    <label class="field"><span>Origen</span><select name="origen"><option>Stamina</option><option>Coach</option><option>Otra</option></select></label>
    <label class="field"><span>Título</span><input name="titulo" list="stamina-list" required placeholder="Ej.: Flotación relajada"></label>
    <datalist id="stamina-list">${store.STAMINA.map((n) => `<option value="${esc(n)}">`).join('')}</datalist>
    <label class="field"><span>Tipo</span><select name="tipo">${Object.entries(TIPOS_SESION).map(([k, v]) => `<option value="${k}">${v}</option>`).join('')}</select></label>
    <div class="grid2">
      <label class="field"><span>Distancia (m)</span><input type="number" inputmode="numeric" name="dist" step="25" value="2000"></label>
      <label class="field"><span>Duración (min)</span><input type="number" inputmode="numeric" name="dur" value="50"></label>
    </div>
    <label class="field"><span>Contenido (una línea por serie, p. ej. "4x50 patada lateral 15\\"")</span><textarea name="contenido" placeholder="300 calentamiento suave&#10;4x50 técnica catch-up 15&quot;&#10;8x100 Z2 20&quot;"></textarea></label>
    <label class="row" style="margin:12px 0"><input type="checkbox" name="tpl" style="width:auto"> Guardar también como plantilla reutilizable</label>
    <button class="btn primary block">Crear sesión</button>
  </form>`;
  document.getElementById('new-form').addEventListener('submit', (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    const series = parseLines(fd.get('contenido'));
    const dist = Number(fd.get('dist')) || 0;
    const sess = store.normalizeSession({
      fecha: fd.get('fecha'),
      origen: fd.get('origen'),
      titulo: fd.get('titulo').trim(),
      tipo_sesion: fd.get('tipo'),
      distancia_total_m: dist,
      duracion_estimada_min: Number(fd.get('dur')) || null,
      bloques: series.length ? [{ nombre: 'Sesión', series }] : [{ nombre: 'Sesión', series: [{ reps: 1, distancia_m: dist, descripcion: `Sesión de la app ${fd.get('origen')}` }] }],
    });
    store.update((st) => {
      st.sessions.push(sess);
      if (fd.get('tpl')) st.templates.push({ ...structuredClone(sess), id: uid(), fecha: null, resultado: store.emptyResult() });
    });
    toast('Sesión creada');
    location.hash = `#/sesion/${sess.id}`;
  });
}

/** "4x50 patada lateral 15"" → serie. */
function parseLines(text) {
  return String(text || '')
    .split('\n')
    .map((l) => l.trim())
    .filter(Boolean)
    .map((l) => {
      const m = l.match(/^(?:(\d+)\s*[x×]\s*)?(\d+)\s*m?\b\s*(.*)$/i);
      if (!m) return { reps: 1, distancia_m: 0, descripcion: l };
      let desc = m[3] || '';
      let descanso = 0;
      const r = desc.match(/(\d+)\s*(?:"|''|s\b|seg)/);
      if (r) {
        descanso = Number(r[1]);
        desc = desc.replace(r[0], '').trim();
      }
      const z = desc.match(/\bZ[1-5](?:-Z[1-5])?\b/i);
      return store.normalizeSerie({ reps: Number(m[1]) || 1, distancia_m: Number(m[2]), descripcion: desc, descanso_s: descanso, zona: z ? z[0].toUpperCase() : '' });
    });
}

// ---------- Plantillas ----------

function viewPlantillas() {
  const tpls = S().templates;
  app.innerHTML = `
  <div class="page-head"><a class="back" href="#/sesiones" aria-label="Volver">‹</a><h1>Plantillas</h1></div>
  <p class="muted">Sesiones reutilizables (p. ej. las de Stamina que se repiten). Crea una desde cualquier sesión con «Guardar como plantilla» o al pegar un JSON.</p>
  ${
    tpls.length
      ? tpls
          .map(
            (t) => `<div class="card">
        <b>${esc(t.titulo)}</b><div class="muted small">${esc(sessionMeta(t))}</div>
        <div class="row" style="margin-top:10px"><input type="date" data-tpl-date="${t.id}" value="${todayISO()}"><button class="btn small primary" data-action="tpl-use" data-id="${t.id}">Usar</button><button class="btn small danger" data-action="tpl-delete" data-id="${t.id}">Borrar</button></div>
      </div>`
          )
          .join('')
      : '<div class="card muted">Aún no tienes plantillas.</div>'
  }`;
}

// ---------- Editar JSON ----------

function viewEditar(id) {
  const s = findSession(id);
  if (!s) return notFound();
  app.innerHTML = `
  <div class="page-head"><a class="back" href="#/sesion/${s.id}" aria-label="Volver">‹</a><h1>Editar sesión</h1></div>
  <textarea class="code" id="edit-json" style="min-height:60vh">${esc(JSON.stringify(store.exportSession(s), null, 2))}</textarea>
  <div class="btn-row"><button class="btn primary" data-action="edit-save" data-id="${s.id}">Guardar cambios</button></div>`;
}

// ---------- Guía ----------

function viewGuia() {
  const css = latestCss(S());
  const zones = css ? computeZones(css.css) : null;
  app.innerHTML = `
  <div class="page-head"><a class="back" href="#/sesiones" aria-label="Volver">‹</a><h1>Guía</h1></div>
  <p class="muted">Todo lo necesario para entender una sesión y hacer cada ejercicio. Dentro de cada sesión, «📖 Cómo se hace» te muestra el ejercicio que toca.</p>

  <h2>Cómo leer una sesión</h2>
  <div class="card tight"><table>${GLOSARIO.map(([k, v]) => `<tr><td style="width:34%"><b>${esc(k)}</b></td><td>${esc(v)}</td></tr>`).join('')}</table></div>

  <h2>Esfuerzo percibido (RPE)</h2>
  <div class="muted small">Cómo de duro lo sientes, del 1 al 10. Lo indica cada serie y lo apuntas al registrar.</div>
  <div class="card tight"><table>${RPE_ESCALA.map(([n, t, d]) => `<tr><td class="num" style="width:14%"><b>${n}</b></td><td><b>${esc(t)}</b><div class="muted small">${esc(d)}</div></td></tr>`).join('')}</table></div>

  <h2>Zonas: qué se siente</h2>
  <div class="card tight"><table>${(zones || []).map((z) => `<tr><td style="width:14%"><span class="dot" style="background:${ZONE_COLORS[z.id]};margin-right:6px"></span><b>${z.id}</b></td><td><b class="num">${esc(z.label)}</b> <span class="muted small">/100 m</span><div class="small">${esc(ZONA_SENSACION[z.id])}</div></td></tr>`).join('')}</table></div>

  <h2>Ejercicios</h2>
  ${EJERCICIOS.map((d) => `<a class="card tight row between" style="text-decoration:none;color:inherit" href="#/guia/${d.id}"><div class="grow"><b>${esc(d.nombre)}</b><div class="muted small">${esc(d.para_que.split('. ')[0])}.</div></div><span class="muted">›</span></a>`).join('')}`;
}

function viewEjercicio(id) {
  const d = byId(id);
  if (!d) return notFound();
  const list = (items) => `<ol class="steps">${items.map((x) => `<li>${esc(x)}</li>`).join('')}</ol>`;
  app.innerHTML = `
  <div class="page-head"><a class="back" href="#/guia" aria-label="Volver">‹</a><h1>${esc(d.nombre)}</h1></div>
  <div class="card drill-page">
    <div class="h-label">Para qué sirve</div><p>${esc(d.para_que)}</p>
    <div class="h-label">Cómo se hace, paso a paso</div>${list(d.como_se_hace)}
    <div class="h-label">Claves</div><div class="chips">${d.claves.map((c) => `<span class="chip key">${esc(c)}</span>`).join('')}</div>
    ${d.errores.length ? `<div class="h-label">Errores típicos y cómo corregirlos</div><ul class="errs">${d.errores.map(([e, c]) => `<li><b>${esc(e)}</b><br><span>→ ${esc(c)}</span></li>`).join('')}</ul>` : ''}
    ${d.extra ? `<p class="muted">${esc(d.extra)}</p>` : ''}
    ${d.seguridad ? `<div class="notice">⚠️ ${esc(d.seguridad)}</div>` : ''}
  </div>`;
}

// ---------- Progreso ----------

function viewProgreso() {
  const st = S();
  const sessions = sortedSessions().filter((s) => s.fecha);
  const done = sessions.filter(isDone);
  const weeks = buildWeeks(st);
  const planned = plannedLongSeries(weeks);
  const today = todayISO();
  const paces = done.map((s) => ({ s, mp: mainPace(s) })).filter((x) => x.mp);
  const css = latestCss(st);
  const totalM = done.reduce((a, s) => a + sessionDistance(s), 0);
  const thisWeek = weekFor(weeks, today);
  const bestPace = paces.length ? Math.min(...paces.map((x) => x.mp.pace)) : null;

  app.innerHTML = `
  <h1>Progreso</h1>
  <div class="tiles" style="margin-top:12px">
    <div class="tile"><div class="label">Sesiones hechas</div><div class="value">${done.length}</div></div>
    <div class="tile"><div class="label">Metros nadados</div><div class="value">${fmtNum(totalM)}</div></div>
    <div class="tile"><div class="label">CSS actual</div><div class="value">${css ? fmtTime(css.css) : '–'}<span class="muted small">/100</span></div><div class="delta">${css ? `test del ${fmtShort(css.fecha)}` : ''}</div></div>
    <div class="tile"><div class="label">Mejor media en principal</div><div class="value">${bestPace ? fmtTime(bestPace) : '–'}<span class="muted small">/100</span></div></div>
  </div>

  <h2>Ritmo medio en la serie principal</h2>
  <div class="muted small">Media por 100 m de las series cronometradas · más arriba = más rápido · banda Z2 como referencia</div>
  <div class="legend"><span><span class="key dot" style="background:var(--accent)"></span>Tu media</span><span><span class="key" style="background:var(--z2);opacity:.6"></span>Límites Z2</span></div>
  <div class="card tight"><div id="ch-pace"></div></div>

  <h2>Brazadas por largo</h2>
  <div class="muted small">Menos brazadas al mismo ritmo = más eficiencia</div>
  <div class="card tight"><div id="ch-strokes"></div></div>

  <h2>Metros por semana</h2>
  <div class="legend">${['carga', 'descarga', 'descanso', 'carrera'].map((t) => `<span><span class="key dot" style="background:var(--${t})"></span>${WEEK_TYPES[t].label}</span>`).join('')}</div>
  <div class="card tight"><div id="ch-weeks"></div></div>

  <h2>Evolución del CSS</h2>
  <div class="muted small">Más arriba = más rápido</div>
  <div class="card tight"><div id="ch-css"></div></div>

  <h2>Serie larga: plan vs. real</h2>
  <div class="muted small">Distancia de cada repetición en la serie principal de resistencia</div>
  <div class="legend"><span><span class="key dash"></span>Plan</span><span><span class="key dot" style="background:var(--accent)"></span>Hecho</span></div>
  <div class="card tight"><div id="ch-long"></div></div>
  ${progressionTable(done, planned, weeks)}

  ${hombroList(done)}
  `;

  const draw = () => {
    // Ritmo
    const z = css ? computeZones(css.css) : null;
    const z2 = z?.find((x) => x.id === 'Z2');
    const pacePts = paces.map(({ s, mp }) => ({ x: s.fecha, y: mp.pace, tip: `${s.titulo} · ${mp.main.serie.reps}x${mp.main.serie.distancia_m}` }));
    const range = pacePts.length ? [pacePts[0].x, pacePts[pacePts.length - 1].x] : null;
    const ref = (v, name) => ({ name, color: 'var(--z2)', reference: true, dashed: true, points: range ? [{ x: range[0], y: v }, { x: range[1], y: v }] : [] });
    lineChart(document.getElementById('ch-pace'), {
      label: 'Ritmo medio por 100 m en la serie principal',
      invert: true,
      timeAxis: true,
      yFormat: (v) => fmtTime(v),
      endLabel: true,
      empty: 'Registra los tiempos de tu primera serie principal para ver la evolución.',
      series: [...(z2 ? [ref(z2.fastSec, 'Z2 rápido'), ref(z2.slowSec, 'Z2 lento')] : []), { name: 'Media', color: 'var(--accent)', points: pacePts }],
    });
    // Brazadas
    lineChart(document.getElementById('ch-strokes'), {
      label: 'Brazadas por largo',
      yFormat: (v) => Math.round(v * 10) / 10,
      endLabel: true,
      empty: 'Apunta las brazadas por largo al registrar.',
      series: [{ name: 'Brazadas', color: 'var(--accent)', points: done.filter((s) => s.resultado.brazadas_por_largo).map((s) => ({ x: s.fecha, y: Number(s.resultado.brazadas_por_largo), tip: s.titulo })) }],
    });
    // Metros por semana: hasta la semana actual (+1 para ver la próxima)
    const visible = weeks.filter((w) => w.mon <= addDays(mondayOf(today), 7)).slice(-26);
    barChart(document.getElementById('ch-weeks'), {
      label: 'Metros nadados por semana',
      empty: 'Sin sesiones registradas todavía.',
      minMax: 4000,
      yFormat: (v) => (v >= 1000 ? `${v / 1000}k` : v),
      bars: visible.map((w) => {
        const m = done.filter((s) => s.fecha >= w.mon && s.fecha <= w.sun).reduce((a, s) => a + sessionDistance(s), 0);
        return { label: fmtShort(w.mon), value: m, color: `var(--${w.tipo})`, tip: `${fmtShort(w.mon)} – ${fmtShort(w.sun)} · ${WEEK_TYPES[w.tipo].label}: <b>${fmtNum(m)} m</b>` };
      }),
    });
    // CSS
    lineChart(document.getElementById('ch-css'), {
      label: 'Evolución del CSS',
      invert: true,
      timeAxis: true,
      yFormat: (v) => fmtTime(v),
      endLabel: true,
      series: [{ name: 'CSS', color: 'var(--accent)', points: [...st.cssTests].sort((a, b) => a.fecha.localeCompare(b.fecha)).map((t) => ({ x: t.fecha, y: cssFromTest(t.t400, t.t200), tip: `400: ${fmtTime(t.t400)} · 200: ${fmtTime(t.t200)}` })) }],
    });
    // Serie larga
    const planPts = [];
    for (const w of weeks) {
      const p = planned.get(w.mon);
      if (p) planPts.push({ x: w.mon, y: p.paso[1], tip: pasoLabel(p.paso) });
    }
    const realPts = done
      .filter((s) => s.tipo_sesion === 'resistencia')
      .map((s) => ({ s, m: mainSet(s) }))
      .filter((x) => x.m)
      .map(({ s, m }) => ({ x: s.fecha, y: m.serie.distancia_m, tip: `${m.serie.reps}x${m.serie.distancia_m}${mainPace(s) ? ` · ${fmtTime(mainPace(s).pace)}/100` : ''}` }));
    lineChart(document.getElementById('ch-long'), {
      label: 'Progresión de la serie larga, plan frente a real',
      yFormat: (v) => `${v}`,
      zeroBase: true,
      height: 220,
      markers: [{ x: st.config.baseEnd, label: 'Fin base' }],
      series: [
        { name: 'Plan', color: 'var(--planned)', step: true, dashed: true, noDots: true, points: planPts, stepEnd: addDays(st.config.raceDate, -14) },
        { name: 'Hecho', color: 'var(--accent)', dotsOnly: true, points: realPts },
      ],
    });
  };
  draw();
  progreso._draw = draw;
}
const progreso = {};

function progressionTable(done, planned, weeks) {
  const res = done.filter((s) => s.tipo_sesion === 'resistencia').map((s) => ({ s, m: mainSet(s), mp: mainPace(s) })).filter((x) => x.m);
  const rows = PROGRESION.flatMap((p) => [
    `<tr><td colspan="3" style="padding-top:14px"><b>${esc(p.periodo)}</b>${p.nota ? ` <span class="muted small">· ${esc(p.nota)}</span>` : ''}</td></tr>`,
    ...p.pasos.map((paso) => {
      const ws = weeks.filter((w) => planned.get(w.mon)?.periodo === p && planned.get(w.mon).paso === paso);
      const hits = res.filter((x) => x.m.serie.reps === paso[0] && x.m.serie.distancia_m === paso[1]);
      const status = hits.length ? `✓ ${hits.map((h) => `${fmtShort(h.s.fecha)}${h.mp ? ` · ${fmtTime(h.mp.pace)}` : ''}`).join('<br>✓ ')}` : '<span class="muted">pendiente</span>';
      const when = ws.length ? `${fmtShort(ws[0].mon)}${ws.length > 1 ? ` – ${fmtShort(ws[ws.length - 1].sun)}` : ''}` : '–';
      return `<tr><td><b>${esc(pasoLabel(paso))}</b></td><td class="small">${when}</td><td class="small">${status}</td></tr>`;
    }),
  ]);
  return `<div class="card tight" style="margin-top:8px"><table><tr><th>Serie</th><th>Semanas previstas</th><th>Hecho (media /100)</th></tr>${rows.join('')}</table></div>`;
}

function hombroList(done) {
  const items = done.filter((s) => s.resultado.hombro > 0 || s.resultado.molestias);
  if (!items.length) return '<h2>Molestias</h2><div class="card muted">Sin molestias registradas 👍</div>';
  return `<h2>Molestias</h2><div class="card tight"><table><tr><th>Fecha</th><th>Hombro</th><th>Detalle</th></tr>${items
    .reverse()
    .map((s) => `<tr><td class="small">${fmtShort(s.fecha)}</td><td>${s.resultado.hombro >= 2 ? '⚠️ ' : ''}${HOMBRO[s.resultado.hombro || 0]}</td><td class="small">${esc(s.resultado.molestias)}${s.material.includes('palas') ? ' <span class="muted">(sesión con palas)</span>' : ''}</td></tr>`)
    .join('')}</table></div>`;
}

// ---------- Ajustes ----------

const IDS_EJERCICIOS = EJERCICIOS.map((e) => e.id).join(', ');
const COACH_PROMPT = `Cuando me des una sesión de natación, añade al final un bloque JSON con este formato exacto para importarla en mi app de seguimiento.

MUY IMPORTANTE: no sé técnica de natación. Explica cada serie como si fuera la primera vez que la hago, con todo el detalle posible:
- En cada bloque, "objetivo": para qué sirve ese bloque en esta sesión.
- En cada serie, "explicacion" con:
  - "objetivo": para qué sirve el ejercicio.
  - "como_se_hace": pasos numerados y concretos (posición del cuerpo, cabeza y mirada, brazos, piernas, respiración, qué hacer al llegar a la pared, cómo controlar el ritmo o el tiempo).
  - "claves": 2-3 sensaciones o consignas cortas para recordar en el agua.
  - "errores": errores típicos, cada uno con su corrección.
- Si el ejercicio está en la guía de mi app, pon además su id en "ejercicio" (puede ser una lista). Ids disponibles: ${IDS_EJERCICIOS}. Aun así, añade en "explicacion" lo específico de esta sesión.
- En "notas_coach", el objetivo general de la sesión y qué es lo más importante hoy.

\`\`\`json
{
  "fecha": "AAAA-MM-DD",
  "tipo_semana": "carga | descarga",
  "tipo_sesion": "tecnica | resistencia | umbral | aguas_abiertas | descarga | test",
  "origen": "Coach",
  "titulo": "Texto corto",
  "distancia_total_m": 2000,
  "duracion_estimada_min": 50,
  "piscina_m": 25,
  "material": ["aletas", "snorkel", "pull-tabla", "palas"],
  "notas_coach": "Objetivo de la sesión y qué es lo más importante hoy",
  "bloques": [
    {
      "nombre": "Técnica",
      "objetivo": "Para qué sirve este bloque",
      "series": [
        {
          "reps": 2,
          "distancia_m": 50,
          "descripcion": "Patada lateral 25 dcha + 25 izda",
          "descanso_s": 15,
          "material": ["aletas"],
          "zona": "Z1",
          "rpe": "3-4",
          "ejercicio": "patada-lateral",
          "explicacion": {
            "objetivo": "Aprender la posición de lado del crol",
            "como_se_hace": ["Paso 1…", "Paso 2…", "Paso 3…"],
            "claves": ["Oreja dentro del agua", "Patada pequeña"],
            "errores": [["Se hunde la cadera", "Apoya el pecho en el agua"]]
          }
        }
      ]
    },
    {
      "nombre": "Principal",
      "objetivo": "Resistencia a ritmo constante",
      "series": [
        {
          "reps": 4,
          "distancia_m": 300,
          "descripcion": "Ritmo constante",
          "descanso_s": 30,
          "material": [],
          "zona": "Z2",
          "ritmo_objetivo_100m": ["2:18", "2:22"],
          "rpe": "5-6",
          "registrar_tiempos": true,
          "ejercicio": "serie-aerobica",
          "explicacion": { "objetivo": "…", "como_se_hace": ["…"], "claves": ["…"], "errores": [["…", "…"]] }
        }
      ]
    }
  ],
  "apple_watch": ["Calentamiento 300 m", "[Trabajo 300 m → Recuperación 30 s] x4", "Enfriamiento 200 m"]
}
\`\`\`

Reglas: "zona" es Z1–Z5 o un rango "Z2-Z4". "ritmo_objetivo_100m" (opcional) fija el ritmo; si no lo pones, la app lo calcula con mi CSS. Marca "registrar_tiempos": true en las series cuyos tiempos quieres que apunte. "rpe" es texto ("3-4", "4→7"). Para varias sesiones, devuelve una lista [ {...}, {...} ].`;

function viewAjustes() {
  const st = S();
  const tests = [...st.cssTests].sort((a, b) => b.fecha.localeCompare(a.fecha));
  const css = latestCss(st);
  app.innerHTML = `
  <h1>Ajustes</h1>

  <h2>Tests CSS</h2>
  <div class="card tight"><table>
    <tr><th>Fecha</th><th class="num">400 m</th><th class="num">200 m</th><th class="num">CSS</th><th></th></tr>
    ${tests.map((t) => `<tr><td>${fmtShort(t.fecha)} ${parseDate(t.fecha).getFullYear()}</td><td class="num">${fmtTime(t.t400)}</td><td class="num">${fmtTime(t.t200)}</td><td class="num"><b>${fmtTime(cssFromTest(t.t400, t.t200))}</b></td><td style="text-align:right"><button class="btn small ghost" data-action="css-delete" data-id="${t.id}" aria-label="Borrar test">✕</button></td></tr>`).join('')}
  </table></div>
  <form class="card" id="css-form">
    <h3>Nuevo test</h3>
    <div class="muted small">Repite el test cada 6-8 semanas, al final de una semana de descarga. CSS = (T400 − T200) / 2.</div>
    <div class="grid3" style="margin-top:8px">
      <label class="field"><span>Fecha</span><input type="date" name="fecha" value="${todayISO()}" required></label>
      <label class="field"><span>400 m</span><input name="t400" inputmode="decimal" placeholder="8:00" required></label>
      <label class="field"><span>200 m</span><input name="t200" inputmode="decimal" placeholder="3:45" required></label>
    </div>
    <div id="css-live" class="live"></div>
    <button class="btn primary block" style="margin-top:8px">Guardar test y recalcular zonas</button>
  </form>

  <h2>Zonas actuales ${css ? `<span class="muted small">(CSS ${fmtTime(css.css)}/100)</span>` : ''}</h2>
  ${css ? zonesTable(computeZones(css.css)) : ''}

  <h2>Fechas del plan</h2>
  <form class="card" id="cfg-form">
    <div class="grid2">
      <label class="field"><span>Inicio del plan (lunes)</span><input type="date" name="planStart" value="${st.config.planStart}"></label>
      <label class="field"><span>Fin del plan base</span><input type="date" name="baseEnd" value="${st.config.baseEnd}"></label>
      <label class="field"><span>Carrera</span><input type="date" name="raceDate" value="${st.config.raceDate}"></label>
      <label class="field"><span>Nombre</span><input name="raceName" value="${esc(st.config.raceName)}"></label>
    </div>
    <button class="btn block">Guardar fechas</button>
  </form>

  <h2>Formato para el coach</h2>
  <div class="card">
    <div class="muted">Copia este texto y pégaselo al coach (Claude) para que te dé cada sesión en el formato que importa la app.</div>
    <div class="btn-row"><button class="btn primary" data-action="copy-prompt">Copiar instrucciones</button></div>
    <details style="margin-top:10px"><summary class="muted">Ver texto</summary><pre class="code">${esc(COACH_PROMPT)}</pre></details>
  </div>

  <h2>Copia de seguridad</h2>
  <div class="card">
    <div class="muted">Los datos se guardan solo en este dispositivo. Exporta de vez en cuando para no perderlos o para pasarlos a otro dispositivo.</div>
    <div class="btn-row">
      <button class="btn primary" data-action="export-all">Exportar todo (JSON)</button>
      <button class="btn" data-action="copy-all">Copiar al portapapeles</button>
    </div>
    <label class="field"><span>Importar copia de seguridad (reemplaza los datos actuales)</span><input type="file" id="backup-file" accept="application/json,.json"></label>
  </div>

  <h2>Zona peligrosa</h2>
  <button class="btn danger block" data-action="reset">Borrar todos los datos</button>
  <p class="muted small" style="margin-top:24px">Natación 70.3 · v1 · ${S().sessions.length} sesiones · ${S().templates.length} plantillas</p>`;

  const f = document.getElementById('css-form');
  const live = () => {
    const a = parseTime(f.t400.value);
    const b = parseTime(f.t200.value);
    const out = document.getElementById('css-live');
    if (a && b && a > b) {
      const c = cssFromTest(a, b);
      const z2 = computeZones(c).find((z) => z.id === 'Z2');
      out.innerHTML = `CSS: <b>${fmtTime(c)}/100</b> · Z2: ${z2.label}${css ? ` <span class="muted small">(antes ${fmtTime(css.css)})</span>` : ''}`;
    } else out.textContent = '';
  };
  f.addEventListener('input', live);
  f.addEventListener('submit', (e) => {
    e.preventDefault();
    const t400 = parseTime(f.t400.value);
    const t200 = parseTime(f.t200.value);
    if (!(t400 > t200 && t200 > 0)) return toast('Revisa los tiempos: el 400 debe ser mayor que el 200');
    store.update((s) => s.cssTests.push({ id: uid(), fecha: f.fecha.value, t400, t200 }));
    toast(`CSS ${fmtTime(cssFromTest(t400, t200))}/100 · zonas recalculadas`);
    viewAjustes();
  });
  document.getElementById('cfg-form').addEventListener('submit', (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    store.update((s) => {
      s.config.planStart = mondayOf(fd.get('planStart'));
      s.config.baseEnd = fd.get('baseEnd');
      s.config.raceDate = fd.get('raceDate');
      s.config.raceName = fd.get('raceName');
    });
    toast('Fechas guardadas');
    viewAjustes();
  });
  document.getElementById('backup-file').addEventListener('change', async (e) => {
    const file = e.target.files[0];
    if (!file) return;
    try {
      const data = JSON.parse(await file.text());
      if (!data.sessions || !data.cssTests) throw new Error('No parece una copia de esta app');
      if (!confirm(`¿Reemplazar los datos actuales por la copia (${data.sessions.length} sesiones)?`)) return;
      store.replaceState(data);
      toast('Copia restaurada');
      viewAjustes();
    } catch (err) {
      toast(`Error: ${err.message}`);
    }
  });
}

function notFound() {
  app.innerHTML = `<div class="card">No encontrada. <a href="#/hoy">Volver a hoy</a></div>`;
}

// ---------- Acciones (delegación) ----------

const actions = {
  'pool-next': () => poolMove(1),
  'pool-prev': () => poolMove(-1),
  'pool-rest': (el) => poolRest(Number(el.dataset.s)),
  'pool-how': () => {
    const o = document.getElementById('pool-overlay');
    o.hidden = false;
    o.querySelector('.pool-overlay-inner').scrollTop = 0;
  },
  'pool-how-close': () => (document.getElementById('pool-overlay').hidden = true),
  'copy-summary': async (el) => {
    await copyText(resultSummary(findSession(el.dataset.id)));
    toast('Resumen copiado: pégaselo al coach');
  },
  'send-watch': async (el) => {
    const s = findSession(el.dataset.id);
    // Copia también el JSON: si la app no se abre, se puede pegar dentro de ella.
    await copyText(JSON.stringify(watchPayload(s)));
    location.href = await watchURL(s);
    toast('Abriendo la app Natación 70.3… Si no se abre, ábrela y pulsa Pegar');
  },
  'copy-json': async (el) => {
    await copyText(JSON.stringify(store.exportSession(findSession(el.dataset.id)), null, 2));
    toast('JSON copiado');
  },
  'save-template': (el) => {
    const s = findSession(el.dataset.id);
    store.update((st) => st.templates.push({ ...structuredClone(s), id: uid(), fecha: null, resultado: store.emptyResult() }));
    toast('Guardada como plantilla');
  },
  move: (el) => {
    const d = document.getElementById('dup-date').value;
    if (!d) return;
    store.update(() => (findSession(el.dataset.id).fecha = d));
    toast(`Movida al ${fmtShort(d)}`);
    render();
  },
  duplicate: (el) => {
    const d = document.getElementById('dup-date').value;
    if (!d) return;
    const s = findSession(el.dataset.id);
    const copy = { ...structuredClone(s), id: uid(), fecha: d, resultado: store.emptyResult() };
    store.update((st) => st.sessions.push(copy));
    toast(`Duplicada el ${fmtShort(d)}`);
    location.hash = `#/sesion/${copy.id}`;
  },
  'delete-session': (el) => {
    if (!confirm('¿Borrar esta sesión y su registro?')) return;
    store.update((st) => (st.sessions = st.sessions.filter((s) => s.id !== el.dataset.id)));
    toast('Sesión borrada');
    location.hash = '#/sesiones';
  },
  'undo-done': (el) => {
    store.update(() => (findSession(el.dataset.id).resultado.completada = false));
    toast('Marcada como no hecha');
    location.hash = `#/sesion/${el.dataset.id}`;
  },
  'paste-clipboard': async () => {
    try {
      document.getElementById('import-text').value = await navigator.clipboard.readText();
      actions['import-parse']();
    } catch {
      toast('No se pudo leer el portapapeles: pega a mano');
    }
  },
  'import-parse': () => {
    const text = document.getElementById('import-text').value;
    try {
      importBuffer = store.parsePasted(text);
    } catch (e) {
      importBuffer = { error: e.message };
    }
    renderImportPreview();
  },
  'import-save': () => {
    if (!importBuffer?.sessions) return;
    const ids = [];
    store.update((st) => {
      importBuffer.sessions.forEach((s, i) => {
        s.fecha = document.querySelector(`[data-imp-date="${i}"]`)?.value || s.fecha;
        // Si ya existe una con la misma fecha y título, se sustituye conservando el registro.
        const prev = st.sessions.find((x) => x.fecha === s.fecha && x.titulo === s.titulo);
        if (prev) {
          if (!s.resultado.completada && prev.resultado.completada) s.resultado = prev.resultado;
          s.id = prev.id;
          st.sessions[st.sessions.indexOf(prev)] = s;
        } else st.sessions.push(s);
        ids.push(s.id);
      });
    });
    toast(`${ids.length} sesión(es) guardada(s)`);
    importBuffer = null;
    location.hash = ids.length === 1 ? `#/sesion/${ids[0]}` : '#/sesiones';
  },
  'import-template': () => {
    if (!importBuffer?.sessions) return;
    store.update((st) => importBuffer.sessions.forEach((s) => st.templates.push({ ...s, id: uid(), fecha: null, resultado: store.emptyResult() })));
    toast('Plantilla(s) guardada(s)');
    importBuffer = null;
    location.hash = '#/plantillas';
  },
  'tpl-use': (el) => {
    const t = S().templates.find((x) => x.id === el.dataset.id);
    const d = document.querySelector(`[data-tpl-date="${el.dataset.id}"]`).value;
    const s = { ...structuredClone(t), id: uid(), fecha: d, resultado: store.emptyResult() };
    store.update((st) => st.sessions.push(s));
    toast(`Añadida el ${fmtShort(d)}`);
    location.hash = `#/sesion/${s.id}`;
  },
  'tpl-delete': (el) => {
    if (!confirm('¿Borrar esta plantilla?')) return;
    store.update((st) => (st.templates = st.templates.filter((t) => t.id !== el.dataset.id)));
    render();
  },
  'edit-save': (el) => {
    try {
      const data = JSON.parse(document.getElementById('edit-json').value);
      const s = store.normalizeSession({ ...data, id: el.dataset.id });
      store.update((st) => {
        const i = st.sessions.findIndex((x) => x.id === el.dataset.id);
        st.sessions[i] = s;
      });
      toast('Cambios guardados');
      location.hash = `#/sesion/${el.dataset.id}`;
    } catch (e) {
      toast(`JSON no válido: ${e.message}`);
    }
  },
  'css-delete': (el) => {
    if (S().cssTests.length <= 1) return toast('Debe quedar al menos un test');
    if (!confirm('¿Borrar este test CSS?')) return;
    store.update((st) => (st.cssTests = st.cssTests.filter((t) => t.id !== el.dataset.id)));
    viewAjustes();
  },
  'copy-prompt': async () => {
    await copyText(COACH_PROMPT);
    toast('Instrucciones copiadas');
  },
  'export-all': () => download(`natacion-70.3-${todayISO()}.json`, JSON.stringify(S(), null, 2)),
  'copy-all': async () => {
    await copyText(JSON.stringify(S(), null, 2));
    toast('Copia de seguridad copiada');
  },
  reset: () => {
    if (!confirm('¿Seguro? Se borran todas las sesiones, registros y tests (se recomienda exportar antes).')) return;
    store.resetState();
    toast('Datos reiniciados');
    location.hash = '#/hoy';
  },
};

document.addEventListener('click', (e) => {
  const el = e.target.closest('[data-action]');
  if (!el || el.disabled) return;
  e.preventDefault();
  actions[el.dataset.action]?.(el);
});

document.addEventListener('keydown', (e) => {
  if (!document.body.classList.contains('pool')) return;
  if (e.key === 'ArrowRight') poolMove(1);
  if (e.key === 'ArrowLeft') poolMove(-1);
});

// ---------- Router ----------

function render() {
  const [, route = 'hoy', arg] = (location.hash || '#/hoy').split('/');
  if (route !== 'piscina') releasePool();
  const tab = { guia: 'sesiones', sesion: 'sesiones', registrar: 'sesiones', importar: 'sesiones', nueva: 'sesiones', plantillas: 'sesiones', editar: 'sesiones' }[route] || route;
  document.querySelectorAll('#nav a').forEach((a) => a.classList.toggle('active', a.dataset.tab === tab));
  const views = {
    hoy: viewHoy,
    calendario: viewCalendario,
    sesiones: () => viewSesiones(arg),
    sesion: () => viewSesion(arg),
    piscina: () => viewPiscina(arg),
    registrar: () => viewRegistrar(arg),
    importar: viewImportar,
    nueva: viewNueva,
    plantillas: viewPlantillas,
    editar: () => viewEditar(arg),
    guia: () => (arg ? viewEjercicio(arg) : viewGuia()),
    progreso: viewProgreso,
    ajustes: viewAjustes,
  };
  (views[route] || viewHoy)();
  if (route !== 'calendario' && route !== 'piscina') window.scrollTo(0, 0);
}

let resizeT;
window.addEventListener('resize', () => {
  clearTimeout(resizeT);
  resizeT = setTimeout(() => {
    if (location.hash.startsWith('#/progreso')) progreso._draw?.();
  }, 200);
});
document.addEventListener('visibilitychange', () => {
  if (document.visibilityState === 'visible' && document.body.classList.contains('pool')) requestWake();
});

store.load();
window.addEventListener('hashchange', render);
render();

// En local (desarrollo) no se registra el service worker para no servir ficheros viejos.
const isDev = ['localhost', '127.0.0.1'].includes(location.hostname);
if ('serviceWorker' in navigator && location.protocol !== 'file:' && !isDev) {
  navigator.serviceWorker.register('sw.js').catch((e) => console.warn('SW', e));
}
