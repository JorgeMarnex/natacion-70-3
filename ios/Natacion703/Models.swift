import Foundation

// Modelo de sesión: el mismo JSON que usa la web app (y que manda el coach).
// La decodificación es tolerante: campos opcionales, números o textos, etc.

struct Sesion: Codable, Hashable, Identifiable, Sendable {
    var id: String
    var fecha: String?
    var tipoSesion: String?
    var titulo: String
    var distanciaTotalM: Int?
    var duracionEstimadaMin: Int?
    var piscinaM: Int?
    var material: [String]
    var notasCoach: String?
    var bloques: [Bloque]

    enum CodingKeys: String, CodingKey {
        case id, fecha, titulo, material, bloques
        case tipoSesion = "tipo_sesion"
        case distanciaTotalM = "distancia_total_m"
        case duracionEstimadaMin = "duracion_estimada_min"
        case piscinaM = "piscina_m"
        case notasCoach = "notas_coach"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        fecha = try? c.decodeIfPresent(String.self, forKey: .fecha)
        tipoSesion = try? c.decodeIfPresent(String.self, forKey: .tipoSesion)
        titulo = (try? c.decodeIfPresent(String.self, forKey: .titulo)) ?? "Sesión de natación"
        distanciaTotalM = c.flexibleInt(.distanciaTotalM)
        duracionEstimadaMin = c.flexibleInt(.duracionEstimadaMin)
        piscinaM = c.flexibleInt(.piscinaM)
        material = c.stringArray(.material)
        notasCoach = try? c.decodeIfPresent(String.self, forKey: .notasCoach)
        bloques = (try? c.decodeIfPresent([Bloque].self, forKey: .bloques)) ?? []
        // Sin id (sesión pegada del coach): se identifica por fecha + título.
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? "\(fecha ?? "sin-fecha")|\(titulo)"
    }

    var distancia: Int {
        let suma = bloques.flatMap(\.series).reduce(0) { $0 + $1.reps * $1.distanciaM }
        return suma > 0 ? suma : (distanciaTotalM ?? 0)
    }

    var fechaDate: Date? {
        guard let fecha else { return nil }
        return Sesion.isoFormatter.date(from: fecha)
    }

    static let isoFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
}

struct Bloque: Codable, Hashable, Sendable {
    var nombre: String
    var objetivo: String?
    var series: [Serie]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        nombre = (try? c.decodeIfPresent(String.self, forKey: .nombre)) ?? "Bloque"
        objetivo = try? c.decodeIfPresent(String.self, forKey: .objetivo)
        series = (try? c.decodeIfPresent([Serie].self, forKey: .series)) ?? []
    }
}

struct Serie: Codable, Hashable, Sendable {
    var reps: Int
    var distanciaM: Int
    var descripcion: String
    var descansoS: Int
    var material: [String]
    var zona: String?
    var rpe: String?
    /// Ritmo objetivo por 100 m, p. ej. ["2:18", "2:22"]. La web lo calcula con el CSS si el coach no lo pone.
    var ritmoObjetivo100m: [String]
    var registrarTiempos: Bool

    enum CodingKeys: String, CodingKey {
        case reps, descripcion, material, zona, rpe
        case distanciaM = "distancia_m"
        case descansoS = "descanso_s"
        case ritmoObjetivo100m = "ritmo_objetivo_100m"
        case registrarTiempos = "registrar_tiempos"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        reps = max(1, c.flexibleInt(.reps) ?? 1)
        distanciaM = c.flexibleInt(.distanciaM) ?? 0
        descripcion = (try? c.decodeIfPresent(String.self, forKey: .descripcion)) ?? ""
        descansoS = c.flexibleInt(.descansoS) ?? 0
        material = c.stringArray(.material)
        zona = try? c.decodeIfPresent(String.self, forKey: .zona)
        rpe = c.flexibleString(.rpe)
        ritmoObjetivo100m = c.stringArray(.ritmoObjetivo100m)
        registrarTiempos = (try? c.decodeIfPresent(Bool.self, forKey: .registrarTiempos)) ?? false
    }

    /// Texto corto: "3×300 m" o "300 m".
    var volumen: String { reps > 1 ? "\(reps)×\(distanciaM) m" : "\(distanciaM) m" }

    /// Tiempo objetivo por repetición a partir del ritmo /100 ("6:54–7:06").
    var objetivoPorRep: String? {
        let secs = ritmoObjetivo100m.compactMap(Tiempo.segundos)
        guard let a = secs.first, distanciaM >= 100 else { return nil }
        let b = secs.count > 1 ? secs[1] : a
        let k = Double(distanciaM) / 100
        return a == b ? Tiempo.texto(a * k) : "\(Tiempo.texto(a * k))–\(Tiempo.texto(b * k))"
    }

    var ritmoTexto: String? {
        ritmoObjetivo100m.isEmpty ? nil : ritmoObjetivo100m.joined(separator: "–") + "/100"
    }
}

enum Tiempo {
    /// "2:18" → 138; "45" → 45.
    static func segundos(_ s: String) -> Double? {
        let parts = s.trimmingCharacters(in: .whitespaces).split(separator: ":").map { Double($0) }
        guard !parts.isEmpty, parts.allSatisfy({ $0 != nil }) else { return nil }
        return parts.compactMap { $0 }.reduce(0) { $0 * 60 + $1 }
    }

    static func texto(_ s: Double) -> String {
        let t = Int(s.rounded())
        return String(format: "%d:%02d", t / 60, t % 60)
    }
}

// MARK: - Decodificación tolerante

extension KeyedDecodingContainer {
    func flexibleInt(_ key: Key) -> Int? {
        if let v = try? decodeIfPresent(Int.self, forKey: key) { return v }
        if let v = try? decodeIfPresent(Double.self, forKey: key) { return Int(v) }
        if let v = try? decodeIfPresent(String.self, forKey: key) { return Int(v) }
        return nil
    }

    func flexibleString(_ key: Key) -> String? {
        if let v = try? decodeIfPresent(String.self, forKey: key) { return v }
        if let v = try? decodeIfPresent(Int.self, forKey: key) { return String(v) }
        if let v = try? decodeIfPresent(Double.self, forKey: key) { return String(v) }
        return nil
    }

    func stringArray(_ key: Key) -> [String] {
        if let v = try? decodeIfPresent([String].self, forKey: key) { return v }
        if let v = try? decodeIfPresent(String.self, forKey: key) { return [v] }
        return []
    }
}
