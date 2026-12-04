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

## App de iOS (nativa)

En `ios/` está **Natación 70.3**, una app nativa (SwiftUI + WorkoutKit). Empezó como puente para mandar las sesiones al Apple Watch y ya hace todo lo que hace la web, así que puedes usar solo la app. La web sigue funcionando y las copias de seguridad sirven en las dos.

| Fase | Contenido | Estado |
|---|---|---|
| 1 | Hoy (cuenta atrás, semana 2+1, serie larga prevista, zonas), Sesiones (pegar del coach, lista, detalle con «Cómo se hace»), modo piscina, Apple Watch, Guía de ejercicios, Ajustes (tests CSS, fechas, importar copia de la web, exportar) | Hecha |
| 2 | Registrar (tiempos, brazadas, RPE, hombro…), rellenarlo con el entreno del reloj desde Salud, Progreso (gráficos), Calendario con el ciclo editable, resumen para el coach | Hecha |
| 3 | Crear sesiones (Stamina u otras, una línea por serie), editar sesiones (datos, bloques, series o como JSON), plantillas, formato para el coach | Hecha |

**Pasar los datos de la web a la app:** en la web, Ajustes → Exportar todo, guarda el fichero en Archivos; en la app, Ajustes → Importar copia de seguridad. La copia de la app (Exportar todo) tiene el mismo formato y se puede abrir en la web.

**Requisitos:** Xcode 16 o posterior, iPhone con iOS 18 o posterior y Apple Watch con watchOS 11 o posterior, cuenta de desarrollador.

### Instalarla en el iPhone

1. Copia `ios/Config/Local.xcconfig.example` como `ios/Config/Local.xcconfig` y pon tu Team ID (Xcode → Settings → Accounts). Este fichero no se sube a git.
2. Abre `ios/Natacion703.xcodeproj` en Xcode.
3. Conecta el iPhone (con el modo desarrollador activado: Ajustes → Privacidad y seguridad → Modo de desarrollador), elígelo arriba como destino y pulsa ▶︎.
4. La primera vez que programes un entreno, iOS pide permiso: acéptalo. Igual la primera vez que pulses **Rellenar con el entreno del reloj** (permiso de lectura de Salud). La capacidad HealthKit va en `Config/Natacion703.entitlements`; con la firma automática Xcode la activa sola en el App ID.

Con la cuenta de pago la app firmada dura un año; para tenerla siempre al día sin el cable, súbela a TestFlight (Product → Archive → Distribute App).

### Uso

1. En la web app (en el iPhone), abre la sesión y pulsa **⌚ Enviar al reloj**. Se abre la app con la sesión. Si no se abre, la sesión queda copiada: abre la app y pulsa Pegar. También vale pegar directamente el JSON que manda el coach.
2. Elige día y hora y pulsa **Programar en el Apple Watch**. O pulsa **Guardar en mis entrenos del reloj** para tenerla en los entrenos personalizados y usarla cuando quieras.
3. En la piscina: en el reloj abre **Entreno**. Verás la sesión programada arriba. Tócala para empezar. Las series se pasan solas al completar la distancia y el descanso se cuenta solo.

### Crear y editar sesiones

- **Del coach:** copia su respuesta (con el bloque JSON) y en Sesiones pulsa **Pegar**. El texto que tienes que darle al coach para que use ese formato está en Ajustes → **Formato para el coach** → Copiar instrucciones.
- **De Stamina u otras:** Sesiones → **+** → Nueva sesión o Stamina. Elige la sesión de Stamina de la lista y escribe el contenido con una línea por serie (`4x50 técnica catch-up 15"`, `8x100 Z2 20"`).
- **Editar:** en el detalle, **Editar**. Cambias los datos, el material, las notas, los bloques y cada serie (repeticiones, distancia, descanso, zona, ritmo, si se apuntan los tiempos, material y ejercicio de la guía). Para cambios grandes, **Editar como JSON**. El registro de la sesión no se toca.
- **Plantillas:** en el detalle, Más acciones → **Guardar como plantilla**. Para usarla, Sesiones → **+** → Plantillas, tócala y elige el día.

### Registrar con el Apple Watch

Al terminar la sesión, en **Registrar** pulsa **Rellenar con el entreno del reloj**. La app busca en Salud el entreno de natación en piscina de ese día (si hay varios, te deja elegir) y rellena:

- **Metros** nadados.
- **Tiempo de cada repetición** de las series cronometradas. El reloj marca cada largo; la app junta los largos seguidos en esfuerzos (una pausa de más de 8 s separa uno de otro) y busca, en orden, las repeticiones de cada serie por su número de largos. Si no encuentra una serie, la deja vacía y lo avisa.
- **Brazadas por largo** de media en la serie principal.

Revisa los tiempos antes de guardar: si paraste a mitad de una repetición o el reloj juntó dos largos, corrígelo a mano (vale `710` o `7.10` para 7:10).

### Cómo se traduce la sesión

| Sesión | En el reloj |
|---|---|
| Bloque «Calentamiento» con una serie | Calentamiento por distancia |
| Cada serie `reps × distancia` con `descanso_s` | Bloque de intervalos: trabajo por distancia + recuperación por tiempo, repetido `reps` veces |
| Serie con otro material (`material` de la serie) | Pausa antes de la serie con lo que hay que ponerse o quitarse: «Ponte aletas → Técnica», «Quítate aletas · ponte snorkel → Catch-up…». Sigue cuando tocas la pantalla |
| Cambio de bloque | Pausa abierta: el reloj espera a que toques la pantalla para seguir |
| Bloque «Vuelta a la calma» con una serie | Enfriamiento por distancia |

El nombre de cada paso lleva el ritmo objetivo (`2:18-2:22/100 · 3x300 pull con palas`). WorkoutKit no permite alertas de ritmo en natación, así que el reloj no avisa si vas rápido o lento: el ritmo se lee en la pantalla del paso.

Las dos pausas se activan o desactivan por separado en los Ajustes de la app. El simulador de iOS no puede programar entrenos (no tiene reloj emparejado): solo se prueba en el iPhone.

### Estructura

```
ios/Natacion703/Models.swift            Estado, sesión, bloque, serie, resultado (mismo JSON que la web)
ios/Natacion703/Plan.swift              Fechas, tiempos, CSS y zonas, semanas 2+1, serie larga, métricas
ios/Natacion703/Guia.swift              Guía de ejercicios y detección del ejercicio de cada serie
ios/Natacion703/Store.swift             Datos de la app (estado.json), importar y exportar
ios/Natacion703/WorkoutBuilder.swift    Sesión → CustomWorkout de WorkoutKit
ios/Natacion703/WatchService.swift      Permiso y programación con WorkoutScheduler
ios/Natacion703/Salud.swift             Lee de Salud los nados del reloj y empareja largos con repeticiones
ios/Natacion703/Coach.swift             Instrucciones para el coach (mismo texto que la web)
ios/Natacion703/*View.swift             Pantallas (Hoy, Calendario, Sesiones, Sesión, Nueva, Editar, Plantillas, Registrar, Piscina, Progreso, Guía, Ajustes)
ios/Natacion703/Datos/                  guia.json e inicial.json, generados desde la web
ios/scripts/generar-datos.mjs           Regenera Datos/ si cambia la guía en la web
ios/Config/                             Bundle id, versión, Info.plist (esquema natacion703), permisos (HealthKit)
```

El enlace de la web es `natacion703://importar?z=…`: el JSON de la sesión comprimido (deflate) en base64url. Si aun así supera el límite de longitud de URL de iOS, la web usa `?portapapeles=1` y la app lee la sesión del portapapeles.
