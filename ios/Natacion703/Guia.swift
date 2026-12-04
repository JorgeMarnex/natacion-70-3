import Foundation

/// Guía de ejercicios (generada desde la web: Datos/guia.json) y detección del ejercicio de cada serie.
struct Ejercicio: Decodable, Identifiable, Hashable, Sendable {
    let id: String
    let nombre: String
    let paraQue: String
    let comoSeHace: [String]
    let claves: [String]
    let errores: [[String]]
    let extra: String
    let seguridad: String

    enum CodingKeys: String, CodingKey {
        case id, nombre, claves, errores, extra, seguridad
        case paraQue = "para_que"
        case comoSeHace = "como_se_hace"
    }
}

struct Guia: Decodable, Sendable {
    let ejercicios: [Ejercicio]
    /// [término, explicación]
    let glosario: [[String]]
    /// [rango, nombre, descripción]
    let rpe: [[String]]
    /// Z1…Z5 → sensación
    let zonas: [String: String]
    let stamina: [String]
    let material: [String]

    static let shared: Guia = {
        guard let url = Bundle.main.url(forResource: "guia", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let g = try? JSONDecoder().decode(Guia.self, from: data) else {
            return Guia(ejercicios: [], glosario: [], rpe: [], zonas: [:], stamina: [], material: [])
        }
        return g
    }()

    func ejercicio(_ id: String) -> Ejercicio? { ejercicios.first { $0.id == id } }

    // MARK: Detección

    private typealias Regla = @Sendable (_ t: String, _ s: Serie) -> Bool

    private static func re(_ patron: String) -> @Sendable (String) -> Bool {
        { $0.range(of: patron, options: .regularExpression) != nil }
    }

    /// Mismas reglas que la web: texto = bloque + descripción + zona, en minúsculas.
    private static let reglas: [String: Regla] = {
        let tiene: @Sendable (Serie, String) -> Bool = { s, m in s.material.contains(m) }
        return [
            "calentamiento": { t, _ in re("calentamiento|estilo libre a elecci")(t) },
            "patada-lateral": { t, _ in re("patada lateral|side ?kick")(t) },
            "catch-up": { t, _ in re("catch.?up|alcance")(t) },
            "contar-brazadas": { t, _ in re("contando brazadas|contar (las )?brazadas|cuenta (las )?brazadas")(t) },
            "progresivos": { t, _ in re("progresiv")(t) },
            "serie-aerobica": { t, s in re("ritmo constante")(t) || (re("\\bz2\\b")(t) && s.distanciaM >= 200) },
            "respiracion-bilateral": { t, _ in re("cada 3|bilateral")(t) },
            "pull": { t, s in re("\\bpull\\b")(t) || (tiene(s, "pull-tabla") && !re("patada")(t)) },
            "palas": { t, s in re("palas")(t) || tiene(s, "palas") },
            "avistamiento": { t, _ in re("avistamiento|sighting")(t) },
            "espalda": { t, _ in re("espalda")(t) },
            "vuelta-calma": { t, _ in re("vuelta a la calma|enfriamiento|\\bcalma\\b")(t) },
            "patada-tabla": { t, s in re("patada")(t) && !re("lateral")(t) && (re("tabla")(t) || s.material.contains { $0.contains("tabla") }) },
            "aletas": { t, s in tiene(s, "aletas") || re("aletas")(t) },
            "snorkel": { t, s in tiene(s, "snorkel") || re("snorkel")(t) },
            "series-umbral": { t, _ in re("umbral|\\bz4\\b")(t) && !re("z2-z4")(t) },
            "sprint": { t, _ in re("sprint|velocidad|\\bz5\\b")(t) },
            "flotacion": { t, _ in re("flotaci|deslizamiento|flecha|streamline")(t) },
            "dedos-arrastrados": { t, _ in re("dedos arrastr|arrastrando (los )?dedos|fingertip|cremallera|zipper")(t) },
            "punos": { t, _ in re("puño")(t) },
            "un-brazo": { t, _ in re("un brazo|single.?arm")(t) },
            "rotacion-636": { t, _ in re("6-3-6|6 patadas|rotaci")(t) },
            "remada": { t, _ in re("remada|scull")(t) },
            "viraje": { t, _ in re("viraje")(t) },
        ]
    }()

    /// Ejercicios de una serie: los que indique el coach o los detectados en el texto.
    func ejercicios(para serie: Serie, bloque: Bloque?) -> [Ejercicio] {
        if !serie.ejercicio.isEmpty { return serie.ejercicio.compactMap(ejercicio) }
        let texto = "\(bloque?.nombre ?? "") \(serie.descripcion) \(serie.zona)".lowercased()
        let encontrados = ejercicios.filter { Self.reglas[$0.id]?(texto, serie) ?? false }
        // El material va después de los ejercicios técnicos; el calentamiento solo si no hay otro.
        let mat: Set = ["aletas", "snorkel"]
        let principales = encontrados.filter { !mat.contains($0.id) }
        var limpios = principales.count > 1 ? principales.filter { $0.id != "calentamiento" } : principales
        limpios.sort { ($0.id == "vuelta-calma" ? 1 : 0) > ($1.id == "vuelta-calma" ? 1 : 0) }
        return limpios + encontrados.filter { mat.contains($0.id) }
    }

    /// La clave más importante de la serie, para tenerla a la vista.
    func claveRapida(_ serie: Serie, bloque: Bloque?) -> String? {
        if let c = serie.explicacion?.claves.first { return c }
        return ejercicios(para: serie, bloque: bloque).first?.claves.first
    }

    func tieneExplicacion(_ serie: Serie, bloque: Bloque?) -> Bool {
        serie.explicacion != nil || !ejercicios(para: serie, bloque: bloque).isEmpty
    }
}
