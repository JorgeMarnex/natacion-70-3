import Foundation
import Observation
import WorkoutKit

/// Programa entrenos en la app Entreno del Apple Watch mediante WorkoutScheduler.
@MainActor
@Observable
final class WatchService {
    private(set) var autorizacion: WorkoutScheduler.AuthorizationState = .notDetermined
    private(set) var programados: [ScheduledWorkoutPlan] = []

    var soportado: Bool { WorkoutScheduler.isSupported }
    var maximo: Int { WorkoutScheduler.maxAllowedScheduledWorkoutCount }

    func refrescar() async {
        guard soportado else { return }
        autorizacion = .init(rawValue: await Self.estadoPermiso()) ?? .notDetermined
        if autorizacion == .authorized {
            programados = await WorkoutScheduler.shared.scheduledWorkouts
        }
    }

    func pedirPermiso() async -> Bool {
        guard soportado else { return false }
        autorizacion = .init(rawValue: await Self.solicitarPermiso()) ?? .notDetermined
        return autorizacion == .authorized
    }

    // AuthorizationState no es Sendable: se lee fuera del actor principal y se devuelve su valor bruto.
    nonisolated private static func estadoPermiso() async -> Int {
        await WorkoutScheduler.shared.authorizationState.rawValue
    }

    nonisolated private static func solicitarPermiso() async -> Int {
        await WorkoutScheduler.shared.requestAuthorization().rawValue
    }

    enum Fallo: LocalizedError {
        case noSoportado, sinPermiso, limite(Int), noAparece

        var errorDescription: String? {
            switch self {
            case .noSoportado: "Este dispositivo no permite programar entrenos (¿simulador o sin Apple Watch emparejado?)."
            case .sinPermiso: "iOS no ha dado permiso para programar entrenos. Hace falta un Apple Watch emparejado con watchOS 11 o posterior. Si rechazaste el permiso, actívalo en la app Ajustes del iPhone → Natación 70.3."
            case .limite(let n): "El reloj admite como máximo \(n) entrenos programados. Quita alguno antiguo."
            case .noAparece: "El reloj no ha aceptado el entreno. Prueba a desactivar las pausas abiertas en Ajustes y vuelve a enviarlo."
            }
        }
    }

    /// Programa el plan para una fecha y hora. Sustituye cualquier programación anterior del mismo plan.
    func programar(_ plan: WorkoutPlan, en fecha: Date) async throws {
        guard soportado else { throw Fallo.noSoportado }
        if autorizacion != .authorized, !(await pedirPermiso()) { throw Fallo.sinPermiso }
        await quitar(planID: plan.id)
        if programados.count >= maximo { throw Fallo.limite(maximo) }
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fecha)
        await WorkoutScheduler.shared.schedule(plan, at: comps)
        programados = await WorkoutScheduler.shared.scheduledWorkouts
        guard programados.contains(where: { $0.plan.id == plan.id }) else { throw Fallo.noAparece }
    }

    func quitar(planID: UUID) async {
        guard soportado, autorizacion == .authorized else { return }
        for p in programados where p.plan.id == planID {
            await WorkoutScheduler.shared.remove(p.plan, at: p.date)
        }
        programados = await WorkoutScheduler.shared.scheduledWorkouts
    }

    func estaProgramado(_ planID: UUID) -> Bool { programados.contains { $0.plan.id == planID } }
}
