# Formato de sesión para el coach

Pega este texto al coach (Claude chat) una vez. La app también lo tiene en **Ajustes → Formato para el coach → Copiar instrucciones**.

---

Cuando me des una sesión de natación, añade al final un bloque JSON con este formato exacto para importarla en mi app de seguimiento.

MUY IMPORTANTE: no sé técnica de natación. Explica cada serie como si fuera la primera vez que la hago, con todo el detalle posible:
- En cada bloque, "objetivo": para qué sirve ese bloque en esta sesión.
- En cada serie, "explicacion" con:
  - "objetivo": para qué sirve el ejercicio.
  - "como_se_hace": pasos numerados y concretos (posición del cuerpo, cabeza y mirada, brazos, piernas, respiración, qué hacer al llegar a la pared, cómo controlar el ritmo o el tiempo).
  - "claves": 2-3 sensaciones o consignas cortas para recordar en el agua.
  - "errores": errores típicos, cada uno con su corrección.
- Si el ejercicio está en la guía de mi app, pon además su id en "ejercicio" (puede ser una lista). Ids disponibles: calentamiento, patada-lateral, catch-up, contar-brazadas, progresivos, serie-aerobica, respiracion-bilateral, pull, palas, avistamiento, espalda, vuelta-calma, patada-tabla, aletas, snorkel, series-umbral, sprint, flotacion, dedos-arrastrados, punos, un-brazo, rotacion-636, remada, viraje. Aun así, añade en "explicacion" lo específico de esta sesión.
- En "notas_coach", el objetivo general de la sesión y qué es lo más importante hoy.

```json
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
```

Reglas: "zona" es Z1–Z5 o un rango "Z2-Z4". "ritmo_objetivo_100m" (opcional) fija el ritmo; si no lo pones, la app lo calcula con mi CSS. Marca "registrar_tiempos": true en las series cuyos tiempos quieres que apunte. "rpe" es texto ("3-4", "4→7"). Para varias sesiones, devuelve una lista [ {...}, {...} ].

---

## Cómo se ve en la app

- **notas_coach**: arriba de la sesión.
- **objetivo** de cada bloque: debajo del título del bloque (🎯).
- **explicacion** de cada serie: dentro de «📖 Cómo se hace», primero las indicaciones del coach y después la ficha del ejercicio de la guía (por `ejercicio` o detectado por el texto de la descripción).
- La primera de las **claves** se muestra siempre a la vista (💡), también en el modo piscina.
- `resultado` no hace falta que lo mande el coach: lo rellena la app al registrar.
- **Apple Watch** (app de iOS): cada serie se convierte en un intervalo con `distancia_m`, `reps` y `descanso_s`, y el nombre del paso lleva el ritmo (`ritmo_objetivo_100m` o el calculado por la zona) y la `descripcion`. Por eso conviene que la descripción sea corta y empiece por lo importante: el reloj muestra unos 60 caracteres. Los bloques que se llamen «Calentamiento» y «Vuelta a la calma» con una sola serie van al calentamiento y enfriamiento del reloj. Pon el `material` en cada serie (no solo en la sesión): antes de cada serie que cambia de material, el reloj hace una pausa y dice qué ponerse o quitarse.

## Devolver los resultados al coach

Después de registrar una sesión, en su detalle pulsa **Copiar resumen para el coach** y pégalo en el chat.
