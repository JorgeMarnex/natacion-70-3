import Foundation
import HealthKit
import WorkoutKit

/// Un paso tal y como se verá en el reloj (para mostrarlo en la app antes de enviarlo).
struct PasoVista: Identifiable, Hashable, Sendable {
    enum Tipo: Sendable { case calentamiento, serie, pausa, material, enfriamiento }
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
/// - Opcional: pausa abierta entre bloques (el reloj espera a que toques para seguir).
/// - Opcional: pausa abierta antes de cada serie que cambia de material, con el material que hay que
///   ponerse o quitarse en el nombre del paso («Ponte aletas», «Quítate palas · ponte snorkel»).
enum WorkoutBuilder {
    static let maxNombre = 60

    static func construir(_ s: Sesion, pausasEntreBloques: Bool = true, pausasMaterial: Bool = true) -> PlanReloj {
        var bloques = s.bloques.filter { !$0.series.isEmpty }
        var pasos: [PasoVista] = []
        var avisos: [String] = []

        /// Material que llevas puesto en cada momento.
        var puesto: [String] = []

        var warmup: WorkoutStep?
        if let b = bloques.first, esSimple(b), b.nombre.range(of: "calentamiento", options: [.caseInsensitive, .diacriticInsensitive]) != nil {
            let serie = b.series[0]
            warmup = WorkoutStep(goal: meta(serie), displayName: nombrePaso(serie, bloque: b))
            var detalle = serie.descripcion
            if !serie.material.isEmpty { detalle += " · Con \(lista(serie.material))" }
            pasos.append(PasoVista(tipo: .calentamiento, titulo: "Calentamiento · \(serie.distanciaM) m", detalle: detalle))
            puesto = serie.material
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
        /// Añade una pausa abierta si toca por cambio de bloque o por cambio de material.
        func pausa(antesDe siguiente: String, material: [String], cambioDeBloque: Bool) {
            let cambio = cambioMaterial(de: puesto, a: material)
            puesto = material
            guard (pausasMaterial && cambio != nil) || (pausasEntreBloques && cambioDeBloque) else { return }
            let nombre = cambio.map { "\($0) → \(siguiente)" } ?? "Siguiente: \(siguiente)"
            intervalos.append(IntervalBlock(steps: [IntervalStep(.recovery, step: WorkoutStep(goal: .open, displayName: recorta(nombre)))], iterations: 1))
            if let cambio {
                pasos.append(PasoVista(tipo: .material, titulo: cambio, detalle: "Pausa antes de: \(siguiente). Toca la pantalla cuando estés listo."))
            } else {
                pasos.append(PasoVista(tipo: .pausa, titulo: "Pausa abierta", detalle: "Antes de: \(siguiente). Toca la pantalla para seguir."))
            }
        }

        for (bi, b) in bloques.enumerated() {
            for (si, serie) in b.series.enumerated() {
                let siguiente = si == 0 ? b.nombre : (serie.descripcion.isEmpty ? b.nombre : serie.descripcion)
                pausa(antesDe: siguiente, material: serie.material, cambioDeBloque: si == 0 && (bi > 0 || warmup != nil))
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
        if cooldown != nil, !intervalos.isEmpty, let b = s.bloques.last(where: { !$0.series.isEmpty }) {
            pausa(antesDe: "vuelta a la calma", material: b.series[0].material, cambioDeBloque: true)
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
        return recorta(n)
    }

    static func recorta(_ n: String) -> String {
        n.count > maxNombre ? String(n.prefix(maxNombre - 1)) + "…" : n
    }

    /// «Quítate aletas · ponte pull-tabla y palas», o nil si no cambia nada.
    static func cambioMaterial(de antes: [String], a despues: [String]) -> String? {
        let norm = { (m: String) in m.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).trimmingCharacters(in: .whitespaces) }
        let a = Set(antes.map(norm)), d = Set(despues.map(norm))
        let quitar = antes.filter { !d.contains(norm($0)) }
        let poner = despues.filter { !a.contains(norm($0)) }
        var partes: [String] = []
        if !quitar.isEmpty { partes.append("quítate \(lista(quitar))") }
        if !poner.isEmpty { partes.append("ponte \(lista(poner))") }
        guard !partes.isEmpty else { return nil }
        let texto = partes.joined(separator: " · ")
        return texto.prefix(1).uppercased() + texto.dropFirst()
    }

    static func lista(_ m: [String]) -> String {
        m.count > 1 ? m.dropLast().joined(separator: ", ") + " y " + m.last! : m.first ?? ""
    }
}
