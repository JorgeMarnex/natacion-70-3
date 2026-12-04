import Foundation

/// Instrucciones para el coach (Claude): cómo tiene que dar cada sesión para importarla en la app.
/// Mismo texto que en la web (js/app.js, COACH_PROMPT); {{IDS}} se cambia por los ids de la guía.
enum Coach {
    static var instrucciones: String {
        plantilla.replacingOccurrences(of: "{{IDS}}", with: Guia.shared.ejercicios.map(\.id).joined(separator: ", "))
    }

    private static let plantilla = #"""
Cuando me des una sesión de natación, añade al final un bloque JSON con este formato exacto para importarla en mi app de seguimiento.

MUY IMPORTANTE: no sé técnica de natación. Explica cada serie como si fuera la primera vez que la hago, con todo el detalle posible:
- En cada bloque, "objetivo": para qué sirve ese bloque en esta sesión.
- En cada serie, "explicacion" con:
  - "objetivo": para qué sirve el ejercicio.
  - "como_se_hace": pasos numerados y concretos (posición del cuerpo, cabeza y mirada, brazos, piernas, respiración, qué hacer al llegar a la pared, cómo controlar el ritmo o el tiempo).
  - "claves": 2-3 sensaciones o consignas cortas para recordar en el agua.
  - "errores": errores típicos, cada uno con su corrección.
- Si el ejercicio está en la guía de mi app, pon además su id en "ejercicio" (puede ser una lista). Ids disponibles: {{IDS}}. Aun así, añade en "explicacion" lo específico de esta sesión.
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
"""#
}
