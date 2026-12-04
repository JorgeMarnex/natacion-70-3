import Foundation

/// Lógica del plan (misma que la web): fechas, tiempos, CSS y zonas, semanas de carga/descarga,
/// progresión de la serie larga y métricas de cada sesión. Las fechas van como texto "AAAA-MM-DD".
enum Plan {
    // MARK: Fechas

    static let calendario: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2
        c.locale = Locale(identifier: "es_ES")
        return c
    }()

    private static let iso: DateFormatter = {
        let f = DateFormatter()
        f.calendar = calendario
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func fecha(_ s: String) -> Date? { iso.date(from: s) }
    static func texto(fecha d: Date) -> String { iso.string(from: d) }
    static func hoy() -> String { texto(fecha: .now) }

    static func sumar(_ s: String, dias n: Int) -> String {
        guard let d = fecha(s), let r = calendario.date(byAdding: .day, value: n, to: d) else { return s }
        return texto(fecha: r)
    }

    static func lunes(de s: String) -> String {
        guard let d = fecha(s) else { return s }
        let dow = calendario.component(.weekday, from: d) // 1 = domingo
        return sumar(s, dias: -((dow + 5) % 7))
    }

    static func dias(desde a: String, hasta b: String) -> Int {
        guard let da = fecha(a), let db = fecha(b) else { return 0 }
        return calendario.dateComponents([.day], from: da, to: db).day ?? 0
    }

    private static func formato(_ plantilla: String) -> DateFormatter {
        let f = DateFormatter()
        f.calendar = calendario
        f.locale = Locale(identifier: "es_ES")
        f.setLocalizedDateFormatFromTemplate(plantilla)
        return f
    }
    private static let fLarga = formato("EEEE d MMMM")
    private static let fLargaAño = formato("EEEE d MMM yyyy")
    private static let fCorta = formato("d MMM")
    private static let fHora = formato("EEEE d MMMM HH:mm")

    /// "viernes, 4 de diciembre"
    static func largo(_ s: String?) -> String {
        guard let s, let d = fecha(s) else { return "Sin fecha" }
        let mismoAño = calendario.component(.year, from: d) == calendario.component(.year, from: .now)
        return (mismoAño ? fLarga : fLargaAño).string(from: d).capitalizedFirst
    }

    /// "4 dic"
    static func corto(_ s: String) -> String { fecha(s).map { fCorta.string(from: $0).replacingOccurrences(of: ".", with: "") } ?? s }
    static func conHora(_ d: Date) -> String { fHora.string(from: d) }

    static func uid() -> String {
        let a = String(UInt64.random(in: 0...UInt64.max), radix: 36).prefix(8)
        let b = String(Int(Date.now.timeIntervalSince1970 * 1000), radix: 36).suffix(4)
        return String(a + b)
    }

    // MARK: Tiempos

    /// Convierte un tiempo escrito a segundos. Acepta "6:58", "6:58.4", "6.58" (teclado iPhone),
    /// "658" (= 6:58), "1:02:03" y "45" (segundos).
    static func segundos(_ entrada: String) -> Double? {
        let s = entrada.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard !s.isEmpty else { return nil }
        if s.contains(":") {
            let partes = s.split(separator: ":", omittingEmptySubsequences: false).map { Double($0) }
            guard partes.allSatisfy({ $0 != nil }) else { return nil }
            return partes.compactMap { $0 }.reduce(0) { $0 * 60 + $1 }
        }
        if s.range(of: #"^\d+\.\d{1,2}$"#, options: .regularExpression) != nil {
            let p = s.split(separator: ".")
            let sec = Double(p[1].count == 1 ? p[1] + "0" : p[1]) ?? 0
            guard sec < 60 else { return nil }
            return (Double(p[0]) ?? 0) * 60 + sec
        }
        if s.range(of: #"^\d+$"#, options: .regularExpression) != nil {
            if s.count <= 2 { return Double(s) }
            let sec = Double(s.suffix(2)) ?? 0
            guard sec < 60 else { return nil }
            return (Double(s.dropLast(2)) ?? 0) * 60 + sec
        }
        return nil
    }

    /// 138 → "2:18"
    static func texto(_ segundos: Double?) -> String {
        guard let segundos, segundos.isFinite else { return "–" }
        let neg = segundos < 0
        let t = Int(abs(segundos).rounded())
        let h = t / 3600, m = (t % 3600) / 60, s = t % 60
        let cuerpo = h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
        return (neg ? "-" : "") + cuerpo
    }

    static func metros(_ n: Int) -> String { n.formatted(.number.locale(Locale(identifier: "es_ES"))) }

    // MARK: CSS y zonas

    struct DefZona: Sendable { let id, nombre, uso: String; let rapido, lento: Int? }

    /// Desfases respecto al CSS (s/100 m): [más rápido, más lento]; nil = abierto.
    static let defZonas: [DefZona] = [
        .init(id: "Z1", nombre: "Recuperación", uso: "Recuperación, calentamiento", rapido: 20, lento: nil),
        .init(id: "Z2", nombre: "Aeróbico", uso: "Aeróbico / resistencia", rapido: 10, lento: 17),
        .init(id: "Z3", nombre: "Tempo", uso: "Tempo / ritmo de carrera", rapido: 4, lento: 9),
        .init(id: "Z4", nombre: "Umbral", uso: "Umbral (CSS)", rapido: -3, lento: 2),
        .init(id: "Z5", nombre: "Velocidad", uso: "Velocidad", rapido: nil, lento: -8),
    ]

    struct Zona: Identifiable, Sendable {
        let id, nombre, uso: String
        let rapido, lento: Double?
        var etiqueta: String { Plan.etiquetaRango(rapido, lento) }
        let relativo: String
    }

    static func etiquetaRango(_ rapido: Double?, _ lento: Double?) -> String {
        switch (rapido, lento) {
        case (nil, let l?): "< \(texto(l))"
        case (let r?, nil): "> \(texto(r))"
        case (let r?, let l?): "\(texto(r)) – \(texto(l))"
        default: "–"
        }
    }

    static func zonas(css: Double) -> [Zona] {
        let c = css.rounded()
        func signo(_ n: Int) -> String { n > 0 ? "+\(n)" : "\(n)" }
        return defZonas.map { z in
            let rel: String = switch (z.rapido, z.lento) {
            case (nil, let l?): "CSS \(l) s o más"
            case (let r?, nil): "CSS +\(r) s o más"
            case (let r?, let l?): "CSS \(signo(r)) a \(signo(l)) s"
            default: ""
            }
            return Zona(id: z.id, nombre: z.nombre, uso: z.uso,
                        rapido: z.rapido.map { c + Double($0) }, lento: z.lento.map { c + Double($0) }, relativo: rel)
        }
    }

    /// Test CSS vigente en una fecha (el último anterior o, si no hay, el primero).
    static func testVigente(_ tests: [TestCSS], en fecha: String? = nil) -> TestCSS? {
        let orden = tests.sorted { $0.fecha < $1.fecha }
        if let fecha, let t = orden.last(where: { $0.fecha <= fecha }) { return t }
        return fecha == nil ? orden.last : orden.first
    }

    struct Ritmo: Sendable {
        let rapido, lento: Double?
        let etiqueta: String
        let delCoach: Bool
    }

    /// Ritmo /100 m de una serie: el que fija el coach o el de su zona según el CSS vigente.
    static func ritmo(_ serie: Serie, zonas: [Zona]?) -> Ritmo? {
        if !serie.ritmoObjetivo100m.isEmpty {
            let s = serie.ritmoObjetivo100m.map(segundos)
            let a = s.first ?? nil
            return Ritmo(rapido: a, lento: (s.count > 1 ? s[1] : nil) ?? a, etiqueta: serie.ritmoObjetivo100m.joined(separator: " – "), delCoach: true)
        }
        guard let zonas, !serie.zona.isEmpty else { return nil }
        let ids = serie.zona.uppercased().matches(of: /Z[1-5]/).map { String($0.output) }
        let zs = ids.compactMap { id in zonas.first { $0.id == id } }
        guard let lenta = zs.min(by: { $0.id < $1.id }), let rapida = zs.max(by: { $0.id < $1.id }) else { return nil }
        return Ritmo(rapido: rapida.rapido, lento: lenta.lento, etiqueta: etiquetaRango(rapida.rapido, lenta.lento), delCoach: false)
    }

    /// Tiempo objetivo por repetición ("6:54 – 7:06"), si hay ritmo cerrado.
    static func objetivoPorRep(_ serie: Serie, _ r: Ritmo?) -> String? {
        guard let r, let a = r.rapido, let b = r.lento else { return nil }
        let k = Double(serie.distanciaM) / 100
        return "\(texto(a * k)) – \(texto(b * k))"
    }

    /// Copia de la sesión con el ritmo calculado en las series largas o cronometradas (para el reloj).
    static func conRitmos(_ s: Sesion, zonas: [Zona]?) -> Sesion {
        var c = s
        for bi in c.bloques.indices {
            for si in c.bloques[bi].series.indices {
                let x = c.bloques[bi].series[si]
                guard x.ritmoObjetivo100m.isEmpty, x.registrarTiempos || x.distanciaM >= 200,
                      let r = ritmo(x, zonas: zonas), let a = r.rapido, let b = r.lento else { continue }
                c.bloques[bi].series[si].ritmoObjetivo100m = [texto(a), texto(b)]
            }
        }
        return c
    }

    // MARK: Semanas

    enum TipoSemana: String, CaseIterable, Sendable {
        case carga, descarga, descanso, carrera
        var nombre: String { rawValue.capitalizedFirst }
        var objetivo: Int { switch self { case .carga: 2; case .descarga: 1; case .descanso: 0; case .carrera: 1 } }
    }

    enum Fase: Sendable {
        case base, especifica, carrera
        var nombre: String { switch self { case .base: "Plan base"; case .especifica: "Preparación específica"; case .carrera: "Semana de carrera" } }
    }

    struct Semana: Identifiable, Sendable {
        let lunes, domingo: String
        let tipo: TipoSemana
        let manual: Bool
        let fase: Fase
        let indice: Int
        var id: String { lunes }
        func contiene(_ f: String?) -> Bool { f.map { $0 >= lunes && $0 <= domingo } ?? false }
    }

    /// Todas las semanas desde el inicio del plan hasta la de la carrera. Por defecto 2 de carga +
    /// 1 de descarga; un cambio manual reinicia el ciclo desde esa semana.
    static func semanas(_ e: Estado) -> [Semana] {
        let carrera = lunes(de: e.config.raceDate)
        var out: [Semana] = []
        var cargas = 0
        var l = lunes(de: e.config.planStart)
        while l <= carrera, out.count < 200 {
            let elegido = e.weekTypes[l].flatMap(TipoSemana.init)
            var tipo = elegido ?? (l == carrera ? .carrera : (cargas >= 2 ? .descarga : .carga))
            if l == carrera, elegido == nil { tipo = .carrera }
            cargas = tipo == .carga ? cargas + 1 : 0
            let fase: Fase = l == carrera ? .carrera : (l <= e.config.baseEnd ? .base : .especifica)
            out.append(Semana(lunes: l, domingo: sumar(l, dias: 6), tipo: tipo, manual: elegido != nil, fase: fase, indice: out.count))
            l = sumar(l, dias: 7)
        }
        return out
    }

    static func semana(_ semanas: [Semana], de f: String) -> Semana? {
        let l = lunes(de: f)
        return semanas.first { $0.lunes == l }
    }

    // MARK: Progresión de la serie larga (sesión B)

    struct Periodo: Sendable {
        let nombre, desde, hasta: String
        let pasos: [(reps: Int, dist: Int)]
        var nota: String = ""
    }

    static let progresion: [Periodo] = [
        .init(nombre: "Dic 2026 – Ene 2027", desde: "2026-11-30", hasta: "2027-01-31", pasos: [(3, 300), (4, 300), (6, 300)]),
        .init(nombre: "Feb – Mar 2027", desde: "2027-02-01", hasta: "2027-03-31", pasos: [(4, 400), (3, 500)]),
        .init(nombre: "Abr – May 2027", desde: "2027-04-01", hasta: "2027-05-31", pasos: [(3, 600), (2, 800)]),
        .init(nombre: "Jun – Jul 2027", desde: "2027-06-01", hasta: "2027-07-31", pasos: [(2, 1000), (1, 1500)]),
        .init(nombre: "Ago – Sep 2027", desde: "2027-08-01", hasta: "2027-09-30", pasos: [(1, 2000)], nota: "a ritmo de carrera (ideal: aguas abiertas + neopreno)"),
    ]

    static func pasoTexto(_ p: (reps: Int, dist: Int)) -> String {
        p.reps == 1 ? "\(metros(p.dist)) m seguidos" : "\(p.reps)x\(p.dist)"
    }

    /// Reparte los pasos de cada periodo entre sus semanas de carga: lunes → paso.
    static func serieLargaPrevista(_ semanas: [Semana]) -> [String: (reps: Int, dist: Int)] {
        var mapa: [String: (reps: Int, dist: Int)] = [:]
        for p in progresion {
            let ws = semanas.filter { $0.tipo == .carga && $0.domingo >= p.desde && $0.lunes <= p.hasta }
            for (i, w) in ws.enumerated() {
                let idx = min(p.pasos.count - 1, (i * p.pasos.count) / ws.count)
                mapa[w.lunes] = p.pasos[idx]
            }
        }
        return mapa
    }

    // MARK: Métricas de sesión

    struct SerieRef: Hashable, Sendable {
        let bloque: Int, serie: Int
        var clave: String { "\(bloque).\(serie)" }
    }

    /// Series cuyo tiempo se registra (registrar_tiempos o, si no hay, las del bloque «Principal»).
    static func seriesCronometradas(_ s: Sesion) -> [SerieRef] {
        var out: [SerieRef] = []
        for (bi, b) in s.bloques.enumerated() {
            for (si, x) in b.series.enumerated() where x.registrarTiempos { out.append(.init(bloque: bi, serie: si)) }
        }
        if !out.isEmpty { return out }
        for (bi, b) in s.bloques.enumerated() where b.nombre.range(of: "principal", options: .caseInsensitive) != nil {
            for si in b.series.indices { out.append(.init(bloque: bi, serie: si)) }
        }
        return out
    }

    /// Serie principal: la de más volumen entre las cronometradas.
    static func seriePrincipal(_ s: Sesion) -> SerieRef? {
        seriesCronometradas(s).max { vol(s, $0) < vol(s, $1) }
    }

    private static func vol(_ s: Sesion, _ r: SerieRef) -> Int {
        let x = s.bloques[r.bloque].series[r.serie]
        return x.reps * x.distanciaM
    }

    /// Ritmo medio /100 m de la serie principal según los tiempos registrados.
    static func ritmoPrincipal(_ s: Sesion) -> Double? {
        guard let m = seriePrincipal(s) else { return nil }
        let x = s.bloques[m.bloque].series[m.serie]
        let t = (s.resultado.tiempos[m.clave] ?? []).compactMap(segundos).filter { $0 > 0 }
        guard !t.isEmpty, x.distanciaM > 0 else { return nil }
        return t.reduce(0, +) / Double(t.count * x.distanciaM) * 100
    }

    static let tiposSesion: [(id: String, nombre: String)] = [
        ("tecnica", "Técnica"), ("resistencia", "Resistencia"), ("umbral", "Umbral"),
        ("aguas_abiertas", "Aguas abiertas"), ("descarga", "Suave / descarga"), ("test", "Test CSS"), ("otra", "Otra"),
    ]

    static func nombreTipo(_ t: String) -> String {
        tiposSesion.first { $0.id == t }?.nombre ?? (t.isEmpty ? "Sesión" : t.replacingOccurrences(of: "_", with: " ").capitalizedFirst)
    }

    static let hombro = ["Nada", "Leve", "Moderada", "Fuerte"]

    /// Texto para pegarle al coach con el resultado de la sesión (igual que en la web).
    static func resumenParaCoach(_ s: Sesion, zonas: [Zona]?) -> String {
        let r = s.resultado
        var l = ["Sesión \(largo(s.fecha ?? hoy()).lowercased()) – \(s.titulo) (\(metros(s.distancia)) m)"]
        for ref in seriesCronometradas(s) {
            let b = s.bloques[ref.bloque], x = b.series[ref.serie]
            let ts = (r.tiempos[ref.clave] ?? []).filter { !$0.isEmpty }
            guard !ts.isEmpty else { continue }
            let secs = ts.compactMap(segundos).filter { $0 > 0 }
            var linea = "\(b.nombre) \(x.reps)x\(x.distanciaM): \(ts.joined(separator: ", "))"
            if !secs.isEmpty, x.distanciaM > 0 { linea += " → media \(texto(secs.reduce(0, +) / Double(secs.count * x.distanciaM) * 100))/100" }
            if let p = ritmo(x, zonas: zonas) { linea += " (objetivo \(p.etiqueta)/100)" }
            l.append(linea)
        }
        if let b = r.brazadasPorLargo { l.append("Brazadas por largo: \(b.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(b)) : String(b))") }
        if let rpe = r.rpeGlobal { l.append("RPE global: \(rpe)/10") }
        l.append("Hombro: \(hombro[min(max(r.hombro, 0), 3)])\(r.molestias.isEmpty ? "" : " – \(r.molestias)")")
        if !r.sensaciones.isEmpty { l.append("Sensaciones: \(r.sensaciones)") }
        if !r.notas.isEmpty { l.append("Notas: \(r.notas)") }
        if let d = r.distanciaRealM, d != s.distanciaTotalM { l.append("Distancia real: \(d) m (planificada \(s.distanciaTotalM) m)") }
        return l.joined(separator: "\n")
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
