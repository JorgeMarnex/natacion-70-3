# Formato de sesión para el coach

Pega este texto al coach (Claude chat) una vez. La app también lo tiene en **Ajustes → Formato para el coach → Copiar instrucciones**.

---

Cuando me des una sesión de natación, añade al final un bloque JSON con este formato exacto para importarla en mi app de seguimiento:

```json
{
  "fecha": "2026-12-11",
  "tipo_semana": "carga",
  "tipo_sesion": "resistencia",
  "origen": "Coach",
  "titulo": "Resistencia 4x300 + técnica",
  "distancia_total_m": 2100,
  "duracion_estimada_min": 55,
  "piscina_m": 25,
  "material": ["aletas", "snorkel", "pull-tabla", "palas"],
  "notas_coach": "Opcional: objetivo de la sesión",
  "bloques": [
    {
      "nombre": "Calentamiento",
      "series": [
        { "reps": 1, "distancia_m": 300, "descripcion": "Suave, estilo libre a elección", "descanso_s": 0, "material": [], "zona": "Z1", "rpe": "3" }
      ]
    },
    {
      "nombre": "Principal",
      "series": [
        {
          "reps": 4,
          "distancia_m": 300,
          "descripcion": "Ritmo constante; respirar cada 3 en el 2º",
          "descanso_s": 30,
          "material": [],
          "zona": "Z2",
          "ritmo_objetivo_100m": ["2:18", "2:22"],
          "rpe": "5-6",
          "registrar_tiempos": true
        }
      ]
    }
  ],
  "apple_watch": [
    "Calentamiento 300 m",
    "[Trabajo 300 m → Recuperación 30 s] x4 (la última, abierta)",
    "Enfriamiento 200 m"
  ]
}
```

Reglas:
- `fecha`: AAAA-MM-DD.
- `tipo_semana`: `carga` | `descarga`.
- `tipo_sesion`: `tecnica` | `resistencia` | `umbral` | `aguas_abiertas` | `descarga` | `test`.
- `zona`: `Z1`–`Z5` o un rango (`"Z2-Z4"`).
- `ritmo_objetivo_100m` (opcional): fija el ritmo. Si no lo pones, la app lo calcula con mi CSS actual.
- `registrar_tiempos: true` en las series cuyos tiempos tengo que apuntar (normalmente la principal).
- `rpe`: texto (`"3-4"`, `"4→7"`).
- `apple_watch` (opcional): pasos para el entreno personalizado del reloj.
- Para varias sesiones a la vez, devuelve una lista `[ {...}, {...} ]`.

---

## Cambios respecto a la propuesta original

- **Nuevos campos opcionales**: `origen`, `notas_coach`, `apple_watch`.
- `rpe` es texto (para que valgan rangos como `"3-4"` o `"4→7"`).
- **`resultado` no hace falta que lo mande el coach**: lo rellena la app al registrar. Si viene, se acepta (incluido `tiempos_principal`).
- Si importas una sesión con la misma fecha y título que una existente, la sustituye y conserva lo que ya hubieras registrado.

## Devolver los resultados al coach

Después de registrar una sesión, en su detalle pulsa **Copiar resumen para el coach** y pégalo en el chat. Ejemplo:

```
Sesión viernes 4 dic 2026 – Resistencia 3x300 + técnica (2000 m)
Principal 3x300: 7:02, 6:58, 7:05 → media 2:21/100 (objetivo 2:18 – 2:22/100)
Brazadas por largo: 19
RPE global: 6/10
Hombro: Leve – hombro derecho con palas
Sensaciones: bien, el 3º costó
```
