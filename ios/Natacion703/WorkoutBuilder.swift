import Foundation
import HealthKit
import WorkoutKit

/// Un paso tal y como se verá en el reloj (para mostrarlo en la app antes de enviarlo).
struct PasoVista: Identifiable, Hashable, Sendable {
    enum Tipo: Sendable { case calentamiento, serie, pausa, enfriamiento }
    let id = UUID()
    let tipo: Tipo
    let titulo: String
    let detalle: String
}

struct PlanReloj: Sendable {
    let workout: CustomWorkout
    let pasos: [PasoVista]
    let avisos: [String]

    func plan(id: UUID) -> WorkoutPlan { WorkoutPlan(.custom(workout), id: id) }
}

/// Convierte una sesión en un entreno personalizado de natación en piscina para el Apple Watch.
///
/// - Calentamiento y vuelta a la calma (si son una sola serie) → pasos de calentamiento / enfriamiento.
/// - Cada serie → un bloque de intervalos: trabajo por distancia + recuperación por tiempo (el descanso),
///   repetido `reps` veces.
/// - Opcional: pausa abierta entre bloques (el reloj espera a que toques para seguir; útil para
///   cambiar de material).
enum WorkoutBuilder {
    static let maxNombre = 60

    static func construir(_ s: Sesion, pausasEntreBloques: Bool = true) -> PlanReloj {
        var bloques = s.bloques.filter { !$0.series.isEmpty }
        var pasos: [PasoVista] = []
        var avisos: [String] = []

        var warmup: WorkoutStep?
        if let b = bloques.first, esSimple(b), b.nombre.range(of: "calentamiento", options: [.caseInsensitive, .diacriticInsensitive]) != nil {
            let serie = b.series[0]
            warmup = WorkoutStep(goal: meta(serie), displayName: nombrePaso(serie, bloque: b))
            pasos.append(PasoVista(tipo: .calentamiento, titulo: "Calentamiento · \(serie.distanciaM) m", detalle: serie.descripcion))
            bloques.removeFirst()
        }

        var cooldown: WorkoutStep?
        var pasoFinal: PasoVista?
        if let b = bloques.last, esSimple(b),
           b.nombre.range(of: "calma|enfriamiento", options: [.regularExpression, .caseInsensitive]) != nil {
            let serie = b.series[0]
            cooldown = WorkoutStep(goal: meta(serie), displayName: nombrePaso(serie, bloque: b))
            pasoFinal = PasoVista(tipo: .enfriamiento, titulo: "Enfriamiento · \(serie.distanciaM) m", detalle: serie.descripcion)
            bloques.removeLast()
        }

        var intervalos: [IntervalBlock] = []
        for (bi, b) in bloques.enumerated() {
            if pausasEntreBloques, bi > 0 || warmup != nil {
                intervalos.append(IntervalBlock(steps: [IntervalStep(.recovery, goal: .open)], iterations: 1))
                pasos.append(PasoVista(tipo: .pausa, titulo: "Pausa abierta", detalle: "Antes de: \(b.nombre). Toca la pantalla para seguir."))
            }
            for serie in b.series {
                var steps = [IntervalStep(.work, step: WorkoutStep(goal: meta(serie), displayName: nombrePaso(serie, bloque: b)))]
                if serie.descansoS > 0 {
                    steps.append(IntervalStep(.recovery, goal: .time(Double(serie.descansoS), .seconds)))
                }
                intervalos.append(IntervalBlock(steps: steps, iterations: serie.reps))

                var titulo = serie.reps > 1 ? "\(serie.reps) × \(serie.distanciaM) m" : "\(serie.distanciaM) m"
                if serie.descansoS > 0 { titulo += " · descanso \(serie.descansoS) s" }
                var detalle = "\(b.nombre): \(serie.descripcion)"
                if let r = serie.ritmoTexto { detalle += " · \(r)" }
                if let o = serie.objetivoPorRep { detalle += " (\(o) cada \(serie.distanciaM))" }
                pasos.append(PasoVista(tipo: .serie, titulo: titulo, detalle: detalle))
                if serie.distanciaM == 0 { avisos.append("«\(serie.descripcion)» no tiene distancia: en el reloj será un paso abierto.") }
            }
        }
        if pausasEntreBloques, cooldown != nil, !intervalos.isEmpty {
            intervalos.append(IntervalBlock(steps: [IntervalStep(.recovery, goal: .open)], iterations: 1))
            pasos.append(PasoVista(tipo: .pausa, titulo: "Pausa abierta", detalle: "Antes de la vuelta a la calma."))
        }
        if let pasoFinal { pasos.append(pasoFinal) }

        if s.bloques.flatMap(\.series).contains(where: { !$0.ritmoObjetivo100m.isEmpty }) {
            avisos.append("El Apple Watch no admite avisos de ritmo en natación: el ritmo objetivo aparece en el nombre de cada paso.")
        }

        let workout = CustomWorkout(
            activity: .swimming,
            location: .indoor,
            displayName: String(s.titulo.prefix(maxNombre)),
            warmup: warmup,
            blocks: intervalos,
            cooldown: cooldown
        )
        return PlanReloj(workout: workout, pasos: pasos, avisos: avisos)
    }

    private static func esSimple(_ b: Bloque) -> Bool { b.series.count == 1 && b.series[0].reps == 1 }

    private static func meta(_ serie: Serie) -> WorkoutGoal {
        serie.distanciaM > 0 ? .distance(Double(serie.distanciaM), .meters) : .open
    }

    /// Nombre que se ve en el reloj durante el paso: descripción + ritmo.
    static func nombrePaso(_ serie: Serie, bloque: Bloque) -> String {
        var n = serie.descripcion.isEmpty ? bloque.nombre : serie.descripcion
        if !serie.ritmoObjetivo100m.isEmpty { n = "\(serie.ritmoObjetivo100m.joined(separator: "-"))/100 · \(n)" }
        return n.count > maxNombre ? String(n.prefix(maxNombre - 1)) + "…" : n
    }
}
