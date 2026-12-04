# Natación 70.3 · Cascais

Web app móvil (PWA) para seguir el entrenamiento de natación hasta el Ironman 70.3 Cascais (23 oct 2027).
HTML + CSS + JavaScript sin dependencias ni paso de compilación. Funciona offline y guarda los datos en el propio dispositivo (localStorage), con exportar/importar en JSON.

## Qué hace

| Pestaña | Contenido |
|---|---|
| **Hoy** | Cuenta atrás, semana actual (carga/descarga, sesiones hechas, serie larga prevista), la sesión de hoy o la próxima, sesiones pendientes de registrar y tus zonas |
| **Modo piscina** | Una serie por pantalla con letra grande: repeticiones, ritmo /100, tiempo objetivo por repetición, descanso, material. Temporizador de descanso, deslizar o botones grandes para avanzar, pantalla siempre encendida si el navegador lo permite |
| **Registrar** | Tiempo de cada repetición (vale `658` o `6.58` para 6:58, pensado para el teclado del iPhone), media /100 al momento, brazadas/largo, RPE 1-10, hombro (nada/leve/moderada/fuerte), molestias, sensaciones y notas |
| **Calendario** | Todas las semanas hasta la carrera, con ciclo 2 carga + 1 descarga editable (cada cambio desplaza el ciclo), fin del plan base, tests CSS y sesiones |
| **Sesiones** | Pegar el JSON del coach, crear sesiones de Stamina u otras, plantillas reutilizables, historial |
| **Progreso** | Ritmo medio en la serie principal (con la banda Z2), brazadas por largo, metros por semana, evolución del CSS, serie larga planificada frente a la real y registro de molestias |
| **Guía** | Cómo leer una sesión, escala RPE, qué se siente en cada zona y 24 ejercicios explicados paso a paso (para qué sirven, cómo se hacen, claves y errores típicos). Cada serie enlaza automáticamente con su ejercicio desde «📖 Cómo se hace», también en el modo piscina |
| **Ajustes** | Tests CSS (las zonas se recalculan solas), fechas del plan, formato para el coach, copia de seguridad |

Formato de sesión para pedirle al coach: [FORMATO_SESION.md](FORMATO_SESION.md).

## Probar en el Mac

```bash
python3 -m http.server 8173
```

Abre http://localhost:8173. En local no se activa el service worker (para que los cambios se vean al recargar).

## Instalar en el iPhone

Para instalarla como app y que funcione offline, Safari necesita servirla por **HTTPS**. Lo más sencillo es un hosting estático gratuito:

- **GitHub Pages**: sube esta carpeta a un repositorio y activa Pages (Settings → Pages → rama `main`, carpeta raíz).
- **Netlify Drop**: arrastra la carpeta a app.netlify.com/drop.

Después, en el iPhone: abre la URL en Safari → Compartir → **Añadir a pantalla de inicio**.

Los datos viven solo en ese iPhone. Exporta una copia de seguridad de vez en cuando (Ajustes → Exportar todo).

> Al publicar cambios, sube `VERSION` en `sw.js` para que el iPhone descargue la versión nueva (se aplica en la segunda apertura).

## Estructura

```
index.html            Shell y navegación
css/styles.css        Tema oscuro de alto contraste
js/app.js             Router y vistas
js/plan.js            CSS y zonas, semanas, progresión de la serie larga, métricas
js/store.js           Persistencia, datos iniciales, importación/normalización
js/charts.js          Gráficos SVG
js/drills.js          Guía de ejercicios y detección del ejercicio de cada serie
js/util.js            Fechas, tiempos, utilidades
sw.js                 Service worker (offline)
manifest.webmanifest  Manifest de la PWA
```

## Zonas (respecto al CSS, s/100 m)

Z1 ≥ +20 · Z2 +10 a +17 · Z3 +4 a +9 · Z4 −3 a +2 · Z5 ≤ −8. Se editan en `ZONE_DEFS` (`js/plan.js`).

## Idea futura

Pasar a app nativa con WorkoutKit (watchOS 11+) para enviar la sesión del día al Apple Watch como entreno personalizado de natación en piscina. El campo `apple_watch` del JSON ya guarda los pasos.
