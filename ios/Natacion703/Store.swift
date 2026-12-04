import CryptoKit
import Foundation
import Observation

enum ImportError: LocalizedError {
    case vacio, formato(String), sinBloques, noEsCopia

    var errorDescription: String? {
        switch self {
        case .vacio: "No hay nada que importar. Copia antes la sesión (JSON) del coach."
        case .formato(let d): "El texto no es un JSON de sesión válido: \(d)"
        case .sinBloques: "La sesión no tiene bloques."
        case .noEsCopia: "El fichero no es una copia de seguridad de la app (Ajustes → Exportar todo)."
        }
    }
}

/// Todos los datos de la app: sesiones, plantillas, tests CSS, plan y estado del reloj.
/// Se guardan en Application Support/estado.json con el mismo formato que la copia de la web.
@MainActor
@Observable
final class Store {
    private(set) var estado: Estado
    var ultimoError: String?

    private static let carpeta: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()
    private static let fichero = carpeta.appendingPathComponent("estado.json")

    init() {
        if let data = try? Data(contentsOf: Self.fichero), let e = try? Self.decoder.decode(Estado.self, from: data) {
            estado = e
        } else {
            estado = Self.inicial()
            Self.migrarVersionAnterior(&estado)
            persistir()
        }
    }

    /// Estado de partida: la primera sesión y el primer test CSS (los mismos que la web).
    static func inicial() -> Estado {
        if let url = Bundle.main.url(forResource: "inicial", withExtension: "json"),
           let data = try? Data(contentsOf: url), let e = try? decoder.decode(Estado.self, from: data) {
            return e
        }
        return Estado(config: Config(), cssTests: [TestCSS(fecha: "2026-11-30", t400: 480, t200: 225, notas: "Primer test")])
    }

    /// La versión 1.0 solo guardaba las sesiones recibidas para el reloj (sesiones.json).
    private static func migrarVersionAnterior(_ e: inout Estado) {
        struct Antigua: Decodable { var sesion: Sesion; var planID: UUID; var programada: Date? }
        let viejo = carpeta.appendingPathComponent("sesiones.json")
        guard let data = try? Data(contentsOf: viejo), let lista = try? decoder.decode([Antigua].self, from: data) else { return }
        for a in lista {
            var id = a.sesion.id
            // Si ya existe (la sesión inicial), se queda la completa: la del enlace venía resumida.
            if let previa = e.sessions.first(where: { $0.fecha == a.sesion.fecha && $0.titulo == a.sesion.titulo }) {
                id = previa.id
            } else {
                e.sessions.append(a.sesion)
            }
            e.reloj[id] = EnReloj(planID: a.planID, programada: a.programada)
        }
        try? FileManager.default.moveItem(at: viejo, to: carpeta.appendingPathComponent("sesiones-migradas.json"))
    }

    // MARK: Consultas

    var config: Config { estado.config }
    var sesiones: [Sesion] { estado.sessions.sorted { ($0.fecha ?? "") < ($1.fecha ?? "") } }
    func sesion(_ id: String) -> Sesion? { estado.sessions.first { $0.id == id } }

    func zonas(en fecha: String? = nil) -> [Plan.Zona]? {
        Plan.testVigente(estado.cssTests, en: fecha).map { Plan.zonas(css: $0.css) }
    }

    var testActual: TestCSS? { Plan.testVigente(estado.cssTests) }
    var semanas: [Plan.Semana] { Plan.semanas(estado) }

    // MARK: Sesiones

    func guardar(_ s: Sesion) {
        if let i = estado.sessions.firstIndex(where: { $0.id == s.id }) {
            estado.sessions[i] = s
        } else {
            estado.sessions.append(s)
        }
        persistir()
    }

    func borrar(_ id: String) {
        estado.sessions.removeAll { $0.id == id }
        estado.reloj[id] = nil
        persistir()
    }

    func mover(_ id: String, a fecha: String) {
        guard var s = sesion(id) else { return }
        s.fecha = fecha
        guardar(s)
    }

    @discardableResult
    func duplicar(_ id: String, a fecha: String) -> Sesion? {
        guard var s = sesion(id) else { return nil }
        s.id = Plan.uid()
        s.fecha = fecha
        s.resultado = Resultado()
        guardar(s)
        return s
    }

    // MARK: Plantillas

    var plantillas: [Sesion] { estado.templates }

    /// Guarda una copia sin fecha ni registro para reutilizarla (como en la web).
    func guardarComoPlantilla(_ s: Sesion) {
        var t = s
        t.id = Plan.uid()
        t.fecha = nil
        t.resultado = Resultado()
        estado.templates.append(t)
        persistir()
    }

    @discardableResult
    func usarPlantilla(_ id: String, fecha: String) -> Sesion? {
        guard var s = estado.templates.first(where: { $0.id == id }) else { return nil }
        s.id = Plan.uid()
        s.fecha = fecha
        s.resultado = Resultado()
        guardar(s)
        return s
    }

    func borrarPlantilla(_ id: String) {
        estado.templates.removeAll { $0.id == id }
        persistir()
    }

    // MARK: Reloj

    /// Estado en el reloj. Sin programar, el id del plan se deriva del de la sesión (siempre el mismo),
    /// así que no hace falta guardar nada al mostrarla.
    func enReloj(_ id: String) -> EnReloj {
        estado.reloj[id] ?? EnReloj(planID: Self.uuid(de: id), programada: nil)
    }

    private static func uuid(de texto: String) -> UUID {
        var bytes = [UInt8](Insecure.MD5.hash(data: Data(("natacion703:" + texto).utf8)))
        bytes[6] = (bytes[6] & 0x0F) | 0x30
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }

    func marcarProgramada(_ id: String, fecha: Date?) {
        var r = enReloj(id)
        r.programada = fecha
        estado.reloj[id] = r
        persistir()
    }

    /// Sincroniza con lo que hay realmente programado en el reloj.
    func sincronizar(planesEnReloj: Set<UUID>) {
        var cambio = false
        for (id, r) in estado.reloj where r.programada != nil && !planesEnReloj.contains(r.planID) {
            estado.reloj[id]?.programada = nil
            cambio = true
        }
        if cambio { persistir() }
    }

    // MARK: Plan y tests

    func añadirTest(_ t: TestCSS) {
        estado.cssTests.append(t)
        persistir()
    }

    func borrarTest(_ id: String) {
        estado.cssTests.removeAll { $0.id == id }
        persistir()
    }

    func actualizarConfig(_ c: Config) {
        estado.config = c
        persistir()
    }

    /// Cambia el tipo de una semana (nil = automático). El ciclo 2+1 se recalcula desde ahí.
    func tipoSemana(_ lunes: String, _ tipo: Plan.TipoSemana?) {
        estado.weekTypes[lunes] = tipo?.rawValue
        persistir()
    }

    // MARK: Importar

    /// Importa una o varias sesiones desde texto (JSON suelto, lista, {sesiones: […]} o dentro de ```json```).
    /// Una sesión con la misma fecha y título que otra ya guardada la sustituye (conservando el registro).
    @discardableResult
    func importar(texto: String) throws -> [Sesion] {
        var t = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { throw ImportError.vacio }
        if let r = t.range(of: "```(?:json)?\\s*([\\s\\S]*?)```", options: .regularExpression) {
            t = String(t[r]).replacingOccurrences(of: "```json", with: "").replacingOccurrences(of: "```", with: "")
        }
        if let i = t.firstIndex(where: { $0 == "{" || $0 == "[" }) { t = String(t[i...]) }
        let data = Data(t.utf8)
        var lista: [Sesion]
        do {
            if t.hasPrefix("[") {
                lista = try Self.decoder.decode([Sesion].self, from: data)
            } else if let env = try? Self.decoder.decode(Envoltorio.self, from: data), !env.sesiones.isEmpty {
                lista = env.sesiones
            } else {
                lista = [try Self.decoder.decode(Sesion.self, from: data)]
            }
        } catch {
            throw ImportError.formato(Self.detalle(error))
        }
        lista = lista.filter { !$0.bloques.isEmpty }
        guard !lista.isEmpty else { throw ImportError.sinBloques }
        let guardadas = lista.map { nueva -> Sesion in
            var s = nueva
            if let previa = estado.sessions.first(where: { $0.id == s.id || ($0.fecha == s.fecha && $0.titulo == s.titulo) }) {
                s.id = previa.id
                if !s.resultado.completada { s.resultado = previa.resultado }
            }
            return s
        }
        guardadas.forEach(guardar)
        return guardadas
    }

    /// natacion703://importar?z=<JSON comprimido (deflate) en base64url>  (o d= sin comprimir).
    @discardableResult
    func importar(url: URL) throws -> [Sesion] {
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

    /// Lee una copia de seguridad (de la web o de esta app) sin aplicarla todavía.
    func leerCopia(_ data: Data) throws -> Estado {
        do { return try Self.decoder.decode(Estado.self, from: data) } catch { throw ImportError.noEsCopia }
    }

    /// Sustituye todos los datos por los de la copia (conserva lo programado en el reloj).
    func restaurar(_ copia: Estado) {
        var e = copia
        if e.cssTests.isEmpty { e.cssTests = estado.cssTests }
        for (id, r) in estado.reloj where e.reloj[id] == nil && e.sessions.contains(where: { $0.id == id }) {
            e.reloj[id] = r
        }
        estado = e
        persistir()
    }

    func exportar() -> Data {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        enc.dateEncodingStrategy = .iso8601
        return (try? enc.encode(estado)) ?? Data()
    }

    // MARK: Persistencia

    private struct Envoltorio: Decodable { var sesiones: [Sesion] }

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private func persistir() {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        do {
            try enc.encode(estado).write(to: Self.fichero, options: .atomic)
        } catch {
            ultimoError = "No se pudo guardar: \(error.localizedDescription)"
        }
    }

    private static func base64url(_ s: String) -> Data? {
        var b64 = s.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64 += "=" }
        return Data(base64Encoded: b64)
    }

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
}
