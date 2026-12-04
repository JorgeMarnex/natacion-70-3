// Genera los datos de la app de iOS a partir de la web, para que el contenido sea idéntico:
//   ios/Natacion703/Datos/guia.json     ejercicios, glosario, escala RPE, zonas, sesiones Stamina, material
//   ios/Natacion703/Datos/inicial.json  estado de partida (plan, primer test CSS, primera sesión)
// Uso (desde la raíz del repositorio):  node ios/scripts/generar-datos.mjs
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';

globalThis.localStorage = { getItem: () => null, setItem() {} };
const root = resolve(process.argv[2] || '.');
const d = await import(root + '/js/drills.js');
const store = await import(root + '/js/store.js');
const out = root + '/ios/Natacion703/Datos/';

const ejercicios = d.EJERCICIOS.map(({ detecta, ...e }) => ({ seguridad: '', extra: '', ...e }));
writeFileSync(out + 'guia.json', JSON.stringify({ ejercicios, glosario: d.GLOSARIO, rpe: d.RPE_ESCALA, zonas: d.ZONA_SENSACION, stamina: store.STAMINA, material: store.MATERIAL }, null, 1));

const st = store.load();
st.sessions.forEach((s) => (s.id = 'inicial-' + s.fecha));
st.cssTests.forEach((t) => (t.id = 'test-inicial'));
writeFileSync(out + 'inicial.json', JSON.stringify(st, null, 1));
console.log(`${ejercicios.length} ejercicios, ${st.sessions.length} sesión inicial`);
// Ojo: las reglas para detectar el ejercicio de cada serie están copiadas a mano en Guia.swift.
