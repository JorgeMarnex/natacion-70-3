import SwiftUI

// Piezas de interfaz compartidas: colores, chips, filas de serie y explicación de ejercicios.

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    static func zona(_ id: String?) -> Color {
        switch id {
        case "Z1": Color(hex: 0x9DC8F7)
        case "Z2": Color(hex: 0x519CED)
        case "Z3": Color(hex: 0x2370CD)
        case "Z4": Color(hex: 0xE76624)
        case "Z5": Color(hex: 0xEB6263)
        default: .gray
        }
    }

    static func semana(_ t: Plan.TipoSemana) -> Color {
        switch t {
        case .carga: Color(hex: 0x338CED)
        case .descarga: Color(hex: 0x00A888)
        case .descanso: Color(hex: 0x6F6F6F)
        case .carrera: Color(hex: 0xE24D8B)
        }
    }

    static let planificado = Color(hex: 0xE76624)
    static let tarjeta = Color(hex: 0x191919)
}

/// Primera zona de un texto ("Z2-Z4" → "Z2").
func primeraZona(_ texto: String) -> String? {
    texto.uppercased().firstMatch(of: /Z[1-5]/).map { String($0.output) }
}

struct Chip: View {
    let texto: String
    var color: Color? = nil
    var icono: String? = nil

    var body: some View {
        HStack(spacing: 5) {
            if let color { Circle().fill(color).frame(width: 8, height: 8) }
            if let icono { Image(systemName: icono).font(.caption2) }
            Text(texto)
        }
        .font(.footnote.weight(.medium))
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.09), in: Capsule())
    }
}

/// Coloca las vistas en filas, saltando de línea cuando no caben.
struct Flujo: Layout {
    var espacio: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ancho = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, fila: CGFloat = 0, maxX: CGFloat = 0
        for v in subviews {
            let t = v.sizeThatFits(.unspecified)
            if x > 0, x + t.width > ancho { x = 0; y += fila + espacio; fila = 0 }
            x += t.width + espacio
            fila = max(fila, t.height)
            maxX = max(maxX, x - espacio)
        }
        return CGSize(width: min(maxX, ancho), height: y + fila)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, fila: CGFloat = 0
        for v in subviews {
            let t = v.sizeThatFits(.unspecified)
            if x > bounds.minX, x + t.width > bounds.maxX { x = bounds.minX; y += fila + espacio; fila = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(t))
            x += t.width + espacio
            fila = max(fila, t.height)
        }
    }
}

struct ChipsMaterial: View {
    let material: [String]
    var body: some View {
        Flujo { ForEach(material, id: \.self) { Chip(texto: $0) } }
    }
}

// MARK: - Serie

struct SerieFila: View {
    let serie: Serie
    let bloque: Bloque
    let zonas: [Plan.Zona]?
    var cronometrada = false
    @State private var abierto = false

    var body: some View {
        let ritmo = Plan.ritmo(serie, zonas: zonas)
        let objetivo = Plan.objetivoPorRep(serie, ritmo)
        let guia = Guia.shared
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(serie.reps > 1 ? "\(serie.reps) × \(serie.distanciaM)" : "\(serie.distanciaM)")
                    .font(.title2.bold().monospacedDigit())
                Text(serie.reps > 1 ? "m · total \(serie.reps * serie.distanciaM)" : "m")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            if !serie.descripcion.isEmpty { Text(serie.descripcion).font(.body) }
            Flujo {
                if !serie.zona.isEmpty || ritmo != nil {
                    Chip(texto: [serie.zona.isEmpty ? "Ritmo" : serie.zona, ritmo.map { "\($0.etiqueta)/100" }].compactMap { $0 }.joined(separator: " · "),
                         color: .zona(primeraZona(serie.zona)))
                }
                if let objetivo, serie.distanciaM >= 100 { Chip(texto: "\(objetivo) cada \(serie.distanciaM)", icono: "stopwatch") }
                if serie.descansoS > 0 { Chip(texto: "Descanso \(serie.descansoS)\"") }
                if let rpe = serie.rpe { Chip(texto: "RPE \(rpe)") }
                ForEach(serie.material, id: \.self) { Chip(texto: $0, icono: "bag") }
            }
            if cronometrada {
                Label("Apunta el tiempo de cada repetición", systemImage: "stopwatch")
                    .font(.footnote).foregroundStyle(Color.accentColor)
            }
            if let clave = guia.claveRapida(serie, bloque: bloque) {
                Text("💡 \(clave)").font(.callout).foregroundStyle(.yellow.opacity(0.9))
            }
            if guia.tieneExplicacion(serie, bloque: bloque) {
                DisclosureGroup(isExpanded: $abierto) {
                    ComoSeHace(serie: serie, bloque: bloque)
                        .padding(.top, 6)
                } label: {
                    Label("Cómo se hace", systemImage: "book")
                        .font(.callout.weight(.semibold))
                }
            }
        }
        .padding(.vertical, 6)
        .overlay(alignment: .leading) {
            if cronometrada {
                RoundedRectangle(cornerRadius: 2).fill(Color.accentColor).frame(width: 3).offset(x: -12)
            }
        }
    }
}

/// Indicaciones del coach (si las hay) y la ficha de cada ejercicio de la guía.
struct ComoSeHace: View {
    let serie: Serie
    let bloque: Bloque?
    var enlaces = true

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let e = serie.explicacion {
                FichaEjercicio(nombre: "Indicaciones del coach", paraQue: e.objetivo, pasos: e.comoSeHace,
                               claves: e.claves, errores: e.errores, extra: e.notas, seguridad: "", destacada: true)
            }
            ForEach(Guia.shared.ejercicios(para: serie, bloque: bloque)) { ej in
                VStack(alignment: .leading, spacing: 6) {
                    FichaEjercicio(ejercicio: ej)
                    if enlaces {
                        NavigationLink(value: Ruta.ejercicio(ej.id)) {
                            Text("Abrir en la guía").font(.footnote)
                        }
                    }
                }
            }
        }
    }
}

struct FichaEjercicio: View {
    let nombre: String
    let paraQue: String
    let pasos: [String]
    let claves: [String]
    let errores: [[String]]
    let extra: String
    let seguridad: String
    var destacada = false

    init(nombre: String, paraQue: String, pasos: [String], claves: [String], errores: [[String]], extra: String, seguridad: String, destacada: Bool = false) {
        self.nombre = nombre; self.paraQue = paraQue; self.pasos = pasos; self.claves = claves
        self.errores = errores; self.extra = extra; self.seguridad = seguridad; self.destacada = destacada
    }

    init(ejercicio e: Ejercicio) {
        self.init(nombre: e.nombre, paraQue: e.paraQue, pasos: e.comoSeHace, claves: e.claves, errores: e.errores, extra: e.extra, seguridad: e.seguridad)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(nombre).font(.headline).foregroundStyle(destacada ? Color.accentColor : .primary)
            if !paraQue.isEmpty {
                (Text("Para qué: ").bold() + Text(paraQue)).font(.callout)
            }
            if !pasos.isEmpty {
                Titulillo("Cómo se hace")
                ForEach(Array(pasos.enumerated()), id: \.offset) { i, p in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(i + 1).").font(.callout.bold().monospacedDigit()).foregroundStyle(Color.accentColor)
                        Text(p).font(.callout)
                    }
                }
            }
            if !claves.isEmpty {
                Titulillo("Claves")
                Flujo { ForEach(claves, id: \.self) { Chip(texto: $0) } }
            }
            if !errores.isEmpty {
                Titulillo("Errores típicos")
                ForEach(Array(errores.enumerated()), id: \.offset) { _, e in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(e.first ?? "").font(.callout.weight(.semibold))
                        if e.count > 1, !e[1].isEmpty { Text("→ \(e[1])").font(.callout).foregroundStyle(.secondary) }
                    }
                }
            }
            if !extra.isEmpty { Text(extra).font(.callout).foregroundStyle(.secondary) }
            if !seguridad.isEmpty {
                Label(seguridad, systemImage: "exclamationmark.triangle.fill")
                    .font(.callout).foregroundStyle(.orange)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(destacada ? 0.08 : 0.05), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct Titulillo: View {
    let texto: String
    init(_ texto: String) { self.texto = texto }
    var body: some View {
        Text(texto.uppercased()).font(.caption.weight(.semibold)).foregroundStyle(.secondary).padding(.top, 2)
    }
}

struct TablaZonas: View {
    let zonas: [Plan.Zona]
    var body: some View {
        ForEach(zonas) { z in
            HStack(spacing: 10) {
                Circle().fill(Color.zona(z.id)).frame(width: 10, height: 10)
                Text(z.id).font(.headline).frame(width: 28, alignment: .leading)
                VStack(alignment: .leading, spacing: 1) {
                    Text(z.uso).font(.subheadline)
                    Text(z.relativo).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text(z.etiqueta).font(.subheadline.bold().monospacedDigit())
            }
        }
    }
}

/// Destinos de navegación de toda la app.
enum Ruta: Hashable {
    case sesion(String)
    case registrar(String)
    case ejercicio(String)
    case plantillas
    case guia
}
