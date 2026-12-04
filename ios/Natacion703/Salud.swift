import Foundation
import HealthKit

/// Lee de Salud los entrenos de natación del Apple Watch para rellenar el registro: metros, tiempo de
/// cada repetición (a partir de los largos que detecta el reloj) y brazadas por largo.
final class SaludService: Sendable {
    private let store = HKHealthStore()

    var disponible: Bool { HKHealthStore.isHealthDataAvailable() }

    private var tiposLectura: Set<HKObjectType> {
        [HKObjectType.workoutType(), HKQuantityType(.swimmingStrokeCount), HKQuantityType(.distanceSwimming)]
    }

    func pedirPermiso() async throws {
        try await store.requestAuthorization(toShare: [], read: tiposLectura)
    }

    /// Entrenos de natación en piscina entre dos fechas, del más reciente al más antiguo.
    func nados(desde: Date, hasta: Date) async throws -> [NadoReloj] {
        let predicado = NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForWorkouts(with: .swimming),
            HKQuery.predicateForSamples(withStart: desde, end: hasta),
        ])
        let consulta = HKSampleQueryDescriptor(predicates: [.workout(predicado)], sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)])
        let entrenos = try await consulta.result(for: store)
        var out: [NadoReloj] = []
        for w in entrenos {
            out.append(try await detalle(w))
        }
        return out
    }

    private func detalle(_ w: HKWorkout) async throws -> NadoReloj {
        let largos = (w.workoutEvents ?? []).filter { $0.type == .lap }.map(\.dateInterval).sorted { $0.start < $1.start }
        let brazadasQ = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.swimmingStrokeCount), predicate: HKQuery.predicateForObjects(from: w))],
            sortDescriptors: [SortDescriptor(\.startDate)])
        let muestras = (try? await brazadasQ.result(for: store)) ?? []
        let distancia = w.statistics(for: HKQuantityType(.distanceSwimming))?.sumQuantity()?.doubleValue(for: .meter())
        let largo = (w.metadata?[HKMetadataKeyLapLength] as? HKQuantity)?.doubleValue(for: .meter())
        return NadoReloj(
            id: w.uuid, inicio: w.startDate, fin: w.endDate, distancia: distancia, largoPiscina: largo,
            largos: largos,
            brazadas: muestras.map { Brazadas(fecha: $0.startDate.addingTimeInterval($0.endDate.timeIntervalSince($0.startDate) / 2),
                                              cuenta: $0.quantity.doubleValue(for: .count())) })
    }
}

struct Brazadas: Sendable { let fecha: Date; let cuenta: Double }

struct NadoReloj: Identifiable, Sendable {
    let id: UUID
    let inicio, fin: Date
    let distancia: Double?
    let largoPiscina: Double?
    /// Cada largo que detectó el reloj (inicio y fin).
    let largos: [DateInterval]
    let brazadas: [Brazadas]

    var duracion: TimeInterval { fin.timeIntervalSince(inicio) }
}

/// Lo que se puede rellenar del registro a partir de un nado del reloj (lógica pura, sin HealthKit).
enum RellenoReloj {
    /// Tramo nadado sin parar: largos seguidos sin una pausa mayor que `hueco` segundos entre ellos.
    struct Esfuerzo: Sendable {
        let largos: [DateInterval]
        var inicio: Date { largos.first!.start }
        var fin: Date { largos.last!.end }
        var duracion: TimeInterval { fin.timeIntervalSince(inicio) }
        var n: Int { largos.count }
    }

    static func esfuerzos(_ largos: [DateInterval], hueco: TimeInterval = 8) -> [Esfuerzo] {
        var out: [[DateInterval]] = []
        for l in largos.sorted(by: { $0.start < $1.start }) {
            if let ultimo = out.last?.last, l.start.timeIntervalSince(ultimo.end) <= hueco {
                out[out.count - 1].append(l)
            } else {
                out.append([l])
            }
        }
        return out.map(Esfuerzo.init)
    }

    struct Resultado: Sendable {
        /// clave de serie ("3.0") → tiempos de cada repetición en segundos
        var tiempos: [String: [Double]] = [:]
        var sinEncontrar: [String] = []
        var distancia: Int?
        var brazadasPorLargo: Double?
        var largosUsados: Int = 0
    }

    /// Empareja las series cronometradas, en orden, con tramos del reloj de su misma longitud
    /// (`reps` tramos seguidos de `distancia / piscina` largos cada uno).
    static func calcular(_ nado: NadoReloj, series: [(clave: String, reps: Int, distancia: Int)], piscina: Int) -> Resultado {
        var r = Resultado()
        if let d = nado.distancia, d > 0 { r.distancia = Int((d / 25).rounded() * 25) }
        let largoPiscina = nado.largoPiscina.map { Int($0.rounded()) } ?? piscina
        let tramos = esfuerzos(nado.largos)
        var cursor = 0
        var largosPrincipal: [DateInterval] = []
        for s in series {
            let largos = max(1, s.distancia / max(largoPiscina, 1))
            if let j = buscar(tramos, desde: cursor, reps: s.reps, largos: largos, tolerancia: 0)
                ?? buscar(tramos, desde: cursor, reps: s.reps, largos: largos, tolerancia: 1)
                ?? buscar(tramos, desde: 0, reps: s.reps, largos: largos, tolerancia: 0) {
                let elegidos = Array(tramos[j..<(j + s.reps)])
                r.tiempos[s.clave] = elegidos.map(\.duracion)
                if elegidos.count * largos > largosPrincipal.count { largosPrincipal = elegidos.flatMap(\.largos) }
                cursor = j + s.reps
            } else {
                r.sinEncontrar.append(s.clave)
            }
        }
        // Brazadas por largo: en la serie principal si se encontró; si no, en todo el entreno.
        let base = largosPrincipal.isEmpty ? nado.largos : largosPrincipal
        let brazadas = nado.brazadas.filter { b in base.contains { $0.contains(b.fecha) } }.reduce(0) { $0 + $1.cuenta }
        if !base.isEmpty, brazadas > 0 {
            r.brazadasPorLargo = (brazadas / Double(base.count) * 10).rounded() / 10
            r.largosUsados = base.count
        }
        return r
    }

    private static func buscar(_ t: [Esfuerzo], desde: Int, reps: Int, largos: Int, tolerancia: Int) -> Int? {
        guard reps > 0, t.count >= reps else { return nil }
        var j = desde
        while j + reps <= t.count {
            if t[j..<(j + reps)].allSatisfy({ abs($0.n - largos) <= tolerancia }) { return j }
            j += 1
        }
        return nil
    }
}
