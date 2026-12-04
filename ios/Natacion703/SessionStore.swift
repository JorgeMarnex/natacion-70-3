import Foundation
import Observation

/// Sesión recibida y su estado en el reloj.
struct SesionGuardada: Codable, Hashable, Identifiable, Sendable {
    var sesion: Sesion
    var importada: Date
    /// Id estable del plan de WorkoutKit, para poder encontrarlo y quitarlo del reloj.
    var planID: UUID
    /// Fecha y hora a la que se programó en el reloj (nil = no programada).
    var programada: Date?

    var id: String { sesion.id }
}

enum ImportError: LocalizedError {
    case vacio, formato(String), sinBloques

    var errorDescription: String? {
        switch self {
        case .vacio: "No hay nada que importar. Copia antes la sesión (JSON) desde la web o del coach."
        case .formato(let d): "El texto no es un JSON de sesión válido: \(d)"
        case .sinBloques: "La sesión no tiene bloques."
        }
    }
}

@MainActor
@Observable
final class SessionStore {
    private(set) var sesiones: [SesionGuardada] = []
    var ultimoError: String?

    private let url: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("sesiones.json")
    }()

    init() { cargar() }

    var ordenadas: [SesionGuardada] {
        sesiones.sorted { ($0.sesion.fecha ?? "") > ($1.sesion.fecha ?? "") }
    }

    func sesion(id: String) -> SesionGuardada? { sesiones.first { $0.id == id } }

    // MARK: Importar

    /// Importa una o varias sesiones desde texto (JSON suelto, lista o dentro de ```json```).
    @discardableResult
    func importar(texto: String) throws -> [SesionGuardada] {
        var t = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { throw ImportError.vacio }
        if let r = t.range(of: "```(?:json)?\\s*([\\s\\S]*?)```", options: .regularExpression) {
            t = String(t[r]).replacingOccurrences(of: "```json", with: "").replacingOccurrences(of: "```", with: "")
        }
        if let i = t.firstIndex(where: { $0 == "{" || $0 == "[" }) { t = String(t[i...]) }
        let data = Data(t.utf8)
        let decoder = JSONDecoder()
        var lista: [Sesion]
        do {
            if t.hasPrefix("[") {
                lista = try decoder.decode([Sesion].self, from: data)
            } else if let envoltorio = try? decoder.decode(Envoltorio.self, from: data), !envoltorio.sesiones.isEmpty {
                lista = envoltorio.sesiones
            } else {
                lista = [try decoder.decode(Sesion.self, from: data)]
            }
        } catch {
            throw ImportError.formato(Self.detalle(error))
        }
        lista = lista.filter { !$0.bloques.isEmpty }
        guard !lista.isEmpty else { throw ImportError.sinBloques }
        return lista.map(guardar)
    }

    /// natacion703://importar?z=<JSON comprimido (deflate) en base64url>  (o d= sin comprimir)
    /// natacion703://importar?portapapeles=1 → el JSON está en el portapapeles (se lee desde la vista).
    @discardableResult
    func importar(url: URL) throws -> [SesionGuardada] {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func valor(_ n: String) -> String? { items.first { $0.name == n }?.value }
        if let z = valor("z") {
            guard let comprimido = Self.base64url(z),
                  let data = try? (comprimido as NSData).decompressed(using: .zlib) as Data,
                  let texto = String(data: data, encoding: .utf8) else { throw ImportError.formato("enlace dañado") }
            return try importar(texto: texto)
        }
        if let d = valor("d") {
            guard let data = Self.base64url(d), let texto = String(data: data, encoding: .utf8) else {
                throw ImportError.formato("enlace dañado")
            }
            return try importar(texto: texto)
        }
        throw ImportError.vacio
    }

    static func usaPortapapeles(_ url: URL) -> Bool {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.contains { $0.name == "portapapeles" } ?? false
    }

    private static func base64url(_ s: String) -> Data? {
        var b64 = s.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64 += "=" }
        return Data(base64Encoded: b64)
    }

    private struct Envoltorio: Decodable { var sesiones: [Sesion] }

    /// Mensaje de error de decodificación legible (qué campo falla).
    private static func detalle(_ error: Error) -> String {
        guard let e = error as? DecodingError else { return error.localizedDescription }
        switch e {
        case .dataCorrupted(let c): return "JSON mal formado (\(c.debugDescription))"
        case .keyNotFound(let k, _): return "falta el campo «\(k.stringValue)»"
        case .typeMismatch(_, let c), .valueNotFound(_, let c):
            return "valor no válido en «\(c.codingPath.map(\.stringValue).joined(separator: "."))»"
        @unknown default: return error.localizedDescription
        }
    }

    /// Añade o sustituye (misma id) conservando el estado de programación.
    private func guardar(_ s: Sesion) -> SesionGuardada {
        if let i = sesiones.firstIndex(where: { $0.id == s.id }) {
            sesiones[i].sesion = s
            sesiones[i].importada = .now
            persistir()
            return sesiones[i]
        }
        let nueva = SesionGuardada(sesion: s, importada: .now, planID: UUID(), programada: nil)
        sesiones.append(nueva)
        persistir()
        return nueva
    }

    func marcarProgramada(_ id: String, fecha: Date?) {
        guard let i = sesiones.firstIndex(where: { $0.id == id }) else { return }
        sesiones[i].programada = fecha
        persistir()
    }

    func borrar(_ id: String) {
        sesiones.removeAll { $0.id == id }
        persistir()
    }

    /// Sincroniza con lo que hay realmente programado en el reloj.
    func sincronizar(planesEnReloj: Set<UUID>) {
        var cambio = false
        for i in sesiones.indices where sesiones[i].programada != nil && !planesEnReloj.contains(sesiones[i].planID) {
            sesiones[i].programada = nil
            cambio = true
        }
        if cambio { persistir() }
    }

    // MARK: Persistencia

    private func cargar() {
        guard let data = try? Data(contentsOf: url) else { return }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        sesiones = (try? dec.decode([SesionGuardada].self, from: data)) ?? []
    }

    private func persistir() {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        do {
            try enc.encode(sesiones).write(to: url, options: .atomic)
        } catch {
            ultimoError = "No se pudo guardar: \(error.localizedDescription)"
        }
    }
}
