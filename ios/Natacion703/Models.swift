import Foundation

// Modelo de datos: el mismo JSON que usa la web app (copia de seguridad «Exportar todo») y que
// manda el coach. La decodificación es tolerante (campos que faltan, números como texto, etc.) y
// la codificación usa las mismas claves, así que una copia de la app se puede abrir en la web.

// MARK: - Estado completo

struct Estado: Codable, Sendable {
    var version = 1
    var config: Config
    var cssTests: [TestCSS]
    /// Tipo de semana elegido a mano, por lunes ("2026-12-14": "descarga").
    var weekTypes: [String: String]
    var sessions: [Sesion]
    var templates: [Sesion]
    /// Solo app: qué sesiones están programadas en el reloj (id de sesión → plan).
    var reloj: [String: EnReloj]

    enum CodingKeys: String, CodingKey { case version, config, cssTests, weekTypes, sessions, templates, reloj }

    init(config: Config, cssTests: [TestCSS], weekTypes: [String: String] = [:], sessions: [Sesion] = [], templates: [Sesion] = [], reloj: [String: EnReloj] = [:]) {
        self.config = config
        self.cssTests = cssTests
        self.weekTypes = weekTypes
        self.sessions = sessions
        self.templates = templates
        self.reloj = reloj
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        guard c.contains(.sessions) || c.contains(.cssTests) || c.contains(.config) else {
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "no es una copia de seguridad de la app"))
        }
        version = c.flexibleInt(.version) ?? 1
        config = (try? c.decodeIfPresent(Config.self, forKey: .config)) ?? Config()
        cssTests = (try? c.decodeIfPresent([TestCSS].self, forKey: .cssTests)) ?? []
        weekTypes = (try? c.decodeIfPresent([String: String].self, forKey: .weekTypes)) ?? [:]
        sessions = (try? c.decodeIfPresent([Sesion].self, forKey: .sessions)) ?? []
        templates = (try? c.decodeIfPresent([Sesion].self, forKey: .templates)) ?? []
        reloj = (try? c.decodeIfPresent([String: EnReloj].self, forKey: .reloj)) ?? [:]
    }
}

struct Config: Codable, Hashable, Sendable {
    var planStart = "2026-11-30"
    var baseEnd = "2027-06-06"
    var raceDate = "2027-10-23"
    var raceName = "Ironman 70.3 Cascais"
    var piscinaM = 25

    enum CodingKeys: String, CodingKey {
        case planStart, baseEnd, raceDate, raceName
        case piscinaM = "piscina_m"
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = Config()
        planStart = (try? c.decodeIfPresent(String.self, forKey: .planStart)) ?? d.planStart
        baseEnd = (try? c.decodeIfPresent(String.self, forKey: .baseEnd)) ?? d.baseEnd
        raceDate = (try? c.decodeIfPresent(String.self, forKey: .raceDate)) ?? d.raceDate
        raceName = (try? c.decodeIfPresent(String.self, forKey: .raceName)) ?? d.raceName
        piscinaM = c.flexibleInt(.piscinaM) ?? d.piscinaM
    }
}

struct TestCSS: Codable, Hashable, Identifiable, Sendable {
    var id: String
    var fecha: String
    var t400: Double
    var t200: Double
    var notas: String

    init(id: String = Plan.uid(), fecha: String, t400: Double, t200: Double, notas: String = "") {
        self.id = id; self.fecha = fecha; self.t400 = t400; self.t200 = t200; self.notas = notas
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? Plan.uid()
        fecha = (try? c.decodeIfPresent(String.self, forKey: .fecha)) ?? Plan.hoy()
        t400 = c.flexibleDouble(.t400) ?? 0
        t200 = c.flexibleDouble(.t200) ?? 0
        notas = (try? c.decodeIfPresent(String.self, forKey: .notas)) ?? ""
    }

    var css: Double { (t400 - t200) / 2 }
}

struct EnReloj: Codable, Hashable, Sendable {
    var planID: UUID
    var programada: Date?
}

// MARK: - Sesión

struct Sesion: Codable, Hashable, Identifiable, Sendable {
    var id: String
    var fecha: String?
    var tipoSemana: String
    var tipoSesion: String
    var origen: String
    var titulo: String
    var distanciaTotalM: Int
    var duracionEstimadaMin: Int?
    var piscinaM: Int
    var material: [String]
    var notasCoach: String
    var bloques: [Bloque]
    var appleWatch: [String]
    var resultado: Resultado

    enum CodingKeys: String, CodingKey {
        case id, fecha, origen, titulo, material, bloques, resultado
        case tipoSemana = "tipo_semana"
        case tipoSesion = "tipo_sesion"
        case distanciaTotalM = "distancia_total_m"
        case duracionEstimadaMin = "duracion_estimada_min"
        case piscinaM = "piscina_m"
        case notasCoach = "notas_coach"
        case appleWatch = "apple_watch"
        // Formato del coach: resultado.tiempos_principal
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? Plan.uid()
        fecha = (try? c.decodeIfPresent(String.self, forKey: .fecha)).flatMap { $0?.isEmpty == false ? $0 : nil }
        tipoSemana = (try? c.decodeIfPresent(String.self, forKey: .tipoSemana)) ?? ""
        tipoSesion = (try? c.decodeIfPresent(String.self, forKey: .tipoSesion)) ?? "tecnica"
        origen = (try? c.decodeIfPresent(String.self, forKey: .origen)) ?? ""
        titulo = (try? c.decodeIfPresent(String.self, forKey: .titulo)).flatMap { $0?.isEmpty == false ? $0 : nil } ?? "Sesión de natación"
        duracionEstimadaMin = c.flexibleInt(.duracionEstimadaMin).flatMap { $0 > 0 ? $0 : nil }
        piscinaM = c.flexibleInt(.piscinaM) ?? 25
        material = c.stringArray(.material)
        notasCoach = (try? c.decodeIfPresent(String.self, forKey: .notasCoach)) ?? ""
        bloques = (try? c.decodeIfPresent([Bloque].self, forKey: .bloques)) ?? []
        appleWatch = c.stringArray(.appleWatch)
        var r = (try? c.decodeIfPresent(Resultado.self, forKey: .resultado)) ?? Resultado()
        let total = c.flexibleInt(.distanciaTotalM) ?? 0
        distanciaTotalM = total > 0 ? total : bloques.reduce(0) { $0 + $1.volumen }
        resultado = Resultado()
        // Compatibilidad con el formato del coach: tiempos_principal → primera serie cronometrada.
        if let tp = r.tiemposPrincipal, !tp.isEmpty, let k = Plan.seriesCronometradas(self).first?.clave, (r.tiempos[k] ?? []).isEmpty {
            r.tiempos[k] = tp
        }
        r.tiemposPrincipal = nil
        resultado = r
    }

    init(id: String = Plan.uid(), fecha: String?, titulo: String, tipoSesion: String = "tecnica", bloques: [Bloque] = []) {
        self.id = id; self.fecha = fecha; self.titulo = titulo; self.tipoSesion = tipoSesion; self.bloques = bloques
        tipoSemana = ""; origen = ""; distanciaTotalM = bloques.reduce(0) { $0 + $1.volumen }
        piscinaM = 25; material = []; notasCoach = ""; appleWatch = []; resultado = Resultado()
    }

    var hecha: Bool { resultado.completada }

    /// Distancia real si se registró; si no, la suma de las series.
    var distancia: Int {
        if let d = resultado.distanciaRealM, d > 0 { return d }
        let suma = bloques.reduce(0) { $0 + $1.volumen }
        return suma > 0 ? suma : distanciaTotalM
    }

    var fechaDate: Date? { fecha.flatMap(Plan.fecha) }
}

struct Bloque: Codable, Hashable, Sendable {
    var nombre: String
    var objetivo: String
    var series: [Serie]

    init(nombre: String, objetivo: String = "", series: [Serie]) {
        self.nombre = nombre; self.objetivo = objetivo; self.series = series
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        nombre = (try? c.decodeIfPresent(String.self, forKey: .nombre)) ?? "Bloque"
        objetivo = (try? c.decodeIfPresent(String.self, forKey: .objetivo)) ?? ""
        series = (try? c.decodeIfPresent([Serie].self, forKey: .series)) ?? []
    }

    var volumen: Int { series.reduce(0) { $0 + $1.reps * $1.distanciaM } }
}

struct Serie: Codable, Hashable, Sendable {
    var reps: Int
    var distanciaM: Int
    var descripcion: String
    var descansoS: Int
    var material: [String]
    var zona: String
    var rpe: String?
    /// Ritmo objetivo por 100 m, p. ej. ["2:18", "2:22"]. Si falta, se calcula con el CSS y la zona.
    var ritmoObjetivo100m: [String]
    var registrarTiempos: Bool
    /// Explicación propia del coach (texto u objeto con pasos, claves y errores).
    var explicacion: Explicacion?
    /// Ids de ejercicios de la guía que indica el coach.
    var ejercicio: [String]

    enum CodingKeys: String, CodingKey {
        case reps, descripcion, material, zona, rpe, explicacion, ejercicio
        case distanciaM = "distancia_m"
        case descansoS = "descanso_s"
        case ritmoObjetivo100m = "ritmo_objetivo_100m"
        case registrarTiempos = "registrar_tiempos"
    }

    init(reps: Int, distanciaM: Int, descripcion: String, descansoS: Int = 0, material: [String] = [], zona: String = "") {
        self.reps = reps; self.distanciaM = distanciaM; self.descripcion = descripcion; self.descansoS = descansoS
        self.material = material; self.zona = zona; ritmoObjetivo100m = []; registrarTiempos = false; ejercicio = []
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        reps = max(1, c.flexibleInt(.reps) ?? 1)
        distanciaM = c.flexibleInt(.distanciaM) ?? 0
        descripcion = (try? c.decodeIfPresent(String.self, forKey: .descripcion)) ?? ""
        descansoS = c.flexibleInt(.descansoS) ?? 0
        material = c.stringArray(.material)
        zona = (try? c.decodeIfPresent(String.self, forKey: .zona)) ?? ""
        rpe = c.flexibleString(.rpe)
        ritmoObjetivo100m = c.stringArray(.ritmoObjetivo100m)
        registrarTiempos = (try? c.decodeIfPresent(Bool.self, forKey: .registrarTiempos)) ?? false
        explicacion = try? c.decodeIfPresent(Explicacion.self, forKey: .explicacion)
        ejercicio = c.stringArray(.ejercicio)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(reps, forKey: .reps)
        try c.encode(distanciaM, forKey: .distanciaM)
        try c.encode(descripcion, forKey: .descripcion)
        try c.encode(descansoS, forKey: .descansoS)
        try c.encode(material, forKey: .material)
        try c.encode(zona, forKey: .zona)
        try c.encodeIfPresent(rpe, forKey: .rpe)
        if !ritmoObjetivo100m.isEmpty { try c.encode(ritmoObjetivo100m, forKey: .ritmoObjetivo100m) }
        if registrarTiempos { try c.encode(true, forKey: .registrarTiempos) }
        try c.encodeIfPresent(explicacion, forKey: .explicacion)
        if !ejercicio.isEmpty { try c.encode(ejercicio, forKey: .ejercicio) }
    }

    /// Texto corto: "3×300 m" o "300 m".
    var volumenTexto: String { reps > 1 ? "\(reps) × \(distanciaM) m" : "\(distanciaM) m" }
    var corto: String { reps > 1 ? "\(reps)×\(distanciaM)" : "\(distanciaM)" }

    /// Tiempo objetivo por repetición a partir del ritmo fijado (para el reloj).
    var objetivoPorRep: String? {
        let secs = ritmoObjetivo100m.compactMap(Plan.segundos)
        guard let a = secs.first, distanciaM >= 100 else { return nil }
        let b = secs.count > 1 ? secs[1] : a
        let k = Double(distanciaM) / 100
        return a == b ? Plan.texto(a * k) : "\(Plan.texto(a * k))–\(Plan.texto(b * k))"
    }

    var ritmoTexto: String? {
        ritmoObjetivo100m.isEmpty ? nil : ritmoObjetivo100m.joined(separator: "–") + "/100"
    }
}

struct Explicacion: Codable, Hashable, Sendable {
    var objetivo = ""
    var comoSeHace: [String] = []
    var claves: [String] = []
    var errores: [[String]] = []
    var notas = ""

    enum CodingKeys: String, CodingKey {
        case objetivo, claves, errores, notas, pasos
        case paraQue = "para_que"
        case comoSeHace = "como_se_hace"
    }

    private struct ErrorObj: Decodable { var error: String?; var correccion: String? }

    init(from decoder: Decoder) throws {
        if let texto = try? decoder.singleValueContainer().decode(String.self) {
            comoSeHace = [texto]
            return
        }
        let c = try decoder.container(keyedBy: CodingKeys.self)
        objetivo = (try? c.decodeIfPresent(String.self, forKey: .objetivo)) ?? (try? c.decodeIfPresent(String.self, forKey: .paraQue)) ?? ""
        comoSeHace = c.stringArray(.comoSeHace)
        if comoSeHace.isEmpty { comoSeHace = c.stringArray(.pasos) }
        claves = c.stringArray(.claves)
        notas = (try? c.decodeIfPresent(String.self, forKey: .notas)) ?? ""
        if let pares = try? c.decodeIfPresent([[String]].self, forKey: .errores) {
            errores = pares
        } else if let objs = try? c.decodeIfPresent([ErrorObj].self, forKey: .errores) {
            errores = objs.map { [$0.error ?? "", $0.correccion ?? ""] }
        } else {
            errores = c.stringArray(.errores).map { [$0, ""] }
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        if !objetivo.isEmpty { try c.encode(objetivo, forKey: .objetivo) }
        try c.encode(comoSeHace, forKey: .comoSeHace)
        if !claves.isEmpty { try c.encode(claves, forKey: .claves) }
        if !errores.isEmpty { try c.encode(errores, forKey: .errores) }
        if !notas.isEmpty { try c.encode(notas, forKey: .notas) }
    }
}

struct Resultado: Codable, Hashable, Sendable {
    var completada = false
    /// Tiempos por serie: clave "bloque.serie" (p. ej. "3.0") → un texto por repetición ("6:58").
    var tiempos: [String: [String]] = [:]
    var brazadasPorLargo: Double?
    var rpeGlobal: Int?
    /// 0 nada, 1 leve, 2 moderada, 3 fuerte.
    var hombro = 0
    var molestias = ""
    var sensaciones = ""
    var notas = ""
    var distanciaRealM: Int?
    var tiemposPrincipal: [String]?

    enum CodingKeys: String, CodingKey {
        case completada, tiempos, hombro, molestias, sensaciones, notas
        case brazadasPorLargo = "brazadas_por_largo"
        case rpeGlobal = "rpe_global"
        case distanciaRealM = "distancia_real_m"
        case tiemposPrincipal = "tiempos_principal"
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        completada = (try? c.decodeIfPresent(Bool.self, forKey: .completada)) ?? false
        if let t = try? c.decodeIfPresent([String: [String]].self, forKey: .tiempos) {
            tiempos = t
        } else if let t = try? c.decodeIfPresent([String: [Double]].self, forKey: .tiempos) {
            tiempos = t.mapValues { $0.map { Plan.texto($0) } }
        }
        brazadasPorLargo = c.flexibleDouble(.brazadasPorLargo)
        rpeGlobal = c.flexibleInt(.rpeGlobal)
        hombro = c.flexibleInt(.hombro) ?? 0
        molestias = (try? c.decodeIfPresent(String.self, forKey: .molestias)) ?? ""
        sensaciones = (try? c.decodeIfPresent(String.self, forKey: .sensaciones)) ?? ""
        notas = (try? c.decodeIfPresent(String.self, forKey: .notas)) ?? ""
        distanciaRealM = c.flexibleInt(.distanciaRealM)
        let tp = c.stringArray(.tiemposPrincipal)
        tiemposPrincipal = tp.isEmpty ? nil : tp
    }
}

// MARK: - Decodificación tolerante

extension KeyedDecodingContainer {
    func flexibleInt(_ key: Key) -> Int? { flexibleDouble(key).map { Int($0.rounded()) } }

    func flexibleDouble(_ key: Key) -> Double? {
        if let v = try? decodeIfPresent(Double.self, forKey: key) { return v }
        if let v = try? decodeIfPresent(String.self, forKey: key) { return Double(v.replacingOccurrences(of: ",", with: ".")) }
        return nil
    }

    func flexibleString(_ key: Key) -> String? {
        if let v = try? decodeIfPresent(String.self, forKey: key) { return v.isEmpty ? nil : v }
        if let v = try? decodeIfPresent(Int.self, forKey: key) { return String(v) }
        if let v = try? decodeIfPresent(Double.self, forKey: key) { return String(v) }
        return nil
    }

    func stringArray(_ key: Key) -> [String] {
        if let v = try? decodeIfPresent([String].self, forKey: key) { return v }
        if let v = try? decodeIfPresent(String.self, forKey: key) { return v.isEmpty ? [] : [v] }
        return []
    }
}
