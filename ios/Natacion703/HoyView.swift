import SwiftUI

/// Cuenta atrás, semana actual, la sesión de hoy (o la próxima), pendientes y zonas.
struct HoyView: View {
    @Environment(Store.self) private var store

    var body: some View {
        let hoy = Plan.hoy()
        let cfg = store.config
        let semanas = store.semanas
        let semana = Plan.semana(semanas, de: hoy)
        let sesiones = store.sesiones
        let deHoy = sesiones.filter { $0.fecha == hoy }
        let proxima = sesiones.first { ($0.fecha ?? "") > hoy && !$0.hecha }
        let pendientes = sesiones.filter { s in
            guard let f = s.fecha else { return false }
            return f < hoy && !s.hecha && f >= Plan.sumar(hoy, dias: -10)
        }
        let test = store.testActual

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Tarjeta {
                        Text("\(Plan.dias(desde: hoy, hasta: cfg.raceDate))")
                            .font(.system(size: 52, weight: .bold).monospacedDigit())
                        Text("días para \(cfg.raceName.replacingOccurrences(of: "Ironman ", with: ""))")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    Tarjeta {
                        let base = Plan.dias(desde: hoy, hasta: cfg.baseEnd)
                        Text(base > 0 ? "\(base)" : "✓").font(.system(size: 34, weight: .bold).monospacedDigit())
                        Text(base > 0 ? "días a fin del plan base (\(Plan.corto(cfg.baseEnd)))" : "Plan base terminado")
                            .font(.footnote).foregroundStyle(.secondary)
                        if let test {
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text("CSS").font(.footnote).foregroundStyle(.secondary)
                                Text(Plan.texto(test.css)).font(.headline.monospacedDigit())
                                Text("/100").font(.footnote).foregroundStyle(.secondary)
                            }
                            .padding(.top, 4)
                        }
                    }
                }

                if let semana { TarjetaSemana(semana: semana, sesiones: sesiones, prevista: Plan.serieLargaPrevista(semanas)[semana.lunes]) }

                Titulo(deHoy.isEmpty ? "Hoy no hay sesión" : "Hoy toca")
                ForEach(deHoy) { TarjetaSesion(sesion: $0, destacada: true) }
                if deHoy.isEmpty {
                    Tarjeta {
                        if let proxima {
                            (Text("Próxima: ").foregroundStyle(.secondary) + Text(Plan.largo(proxima.fecha)).bold())
                        } else {
                            Text("No hay próximas sesiones planificadas. Pega la sesión del coach en la pestaña Sesiones.")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if !pendientes.isEmpty {
                    Titulo("Pendiente de registrar")
                    ForEach(pendientes) { s in
                        NavigationLink(value: Ruta.registrar(s.id)) {
                            Tarjeta {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(Plan.largo(s.fecha)).font(.footnote).foregroundStyle(.secondary)
                                        Text(s.titulo).font(.headline)
                                    }
                                    Spacer()
                                    Chip(texto: "Registrar", color: .orange)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                if let proxima {
                    if !deHoy.isEmpty { Titulo("Próxima sesión") }
                    TarjetaSesion(sesion: proxima)
                }

                if let test {
                    Titulo("Tus zonas")
                    Tarjeta { TablaZonas(zonas: Plan.zonas(css: test.css)) }
                }
            }
            .padding()
        }
        .navigationTitle("Hoy")
    }
}

struct Tarjeta<Contenido: View>: View {
    @ViewBuilder let contenido: Contenido
    var body: some View {
        VStack(alignment: .leading, spacing: 6) { contenido }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color.tarjeta, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct Titulo: View {
    let texto: String
    init(_ texto: String) { self.texto = texto }
    var body: some View { Text(texto).font(.title3.bold()).padding(.top, 6) }
}

struct TarjetaSemana: View {
    let semana: Plan.Semana
    let sesiones: [Sesion]
    let prevista: (reps: Int, dist: Int)?

    var body: some View {
        let enSemana = sesiones.filter { semana.contiene($0.fecha) }
        let hechas = enSemana.filter(\.hecha).count
        let objetivo = semana.tipo.objetivo
        Tarjeta {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Semana \(semana.indice + 1) · \(Plan.corto(semana.lunes)) – \(Plan.corto(semana.domingo))")
                        .font(.footnote).foregroundStyle(.secondary)
                    Flujo {
                        Chip(texto: semana.tipo.nombre, color: .semana(semana.tipo))
                        Chip(texto: semana.fase.nombre)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    HStack(spacing: 4) {
                        ForEach(0..<max(objetivo, hechas), id: \.self) { i in
                            Circle().fill(i < hechas ? Color.green : Color.white.opacity(0.15)).frame(width: 12, height: 12)
                        }
                    }
                    Text("\(hechas)/\(objetivo) sesiones").font(.footnote).foregroundStyle(.secondary)
                }
            }
            if let prevista {
                (Text("Serie larga prevista (sesión B): ") + Text(Plan.pasoTexto(prevista)).bold() + Text(" a Z2").foregroundStyle(.secondary))
                    .font(.subheadline).padding(.top, 4)
            }
        }
    }
}

struct TarjetaSesion: View {
    let sesion: Sesion
    var destacada = false
    @Environment(Router.self) private var router

    var body: some View {
        Tarjeta {
            HStack {
                Text(Plan.largo(sesion.fecha)).font(.footnote).foregroundStyle(.secondary)
                Spacer()
                if sesion.hecha { Chip(texto: "Hecha", color: .green) }
            }
            Text(sesion.titulo).font(.title3.bold())
            Text(resumenSesion(sesion)).font(.subheadline).foregroundStyle(.secondary)
            if !sesion.material.isEmpty { ChipsMaterial(material: sesion.material).padding(.top, 2) }
            if let r = Plan.ritmoPrincipal(sesion) {
                (Text("Principal: ").foregroundStyle(.secondary) + Text("\(Plan.texto(r))/100").bold() + Text(" de media").foregroundStyle(.secondary))
                    .font(.subheadline)
            }
            HStack(spacing: 10) {
                Button {
                    router.piscina = sesion.id
                } label: {
                    Label("Piscina", systemImage: "figure.pool.swim").labelStyle(.titleOnly).lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                NavigationLink(value: Ruta.sesion(sesion.id)) {
                    Text("Detalle").lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                NavigationLink(value: Ruta.registrar(sesion.id)) {
                    Text(sesion.hecha ? "Editar" : "Registrar").lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .controlSize(.large)
            .padding(.top, 6)
        }
        .overlay {
            if destacada { RoundedRectangle(cornerRadius: 16).stroke(Color.accentColor.opacity(0.6), lineWidth: 1.5) }
        }
    }
}

func resumenSesion(_ s: Sesion) -> String {
    var p: [String] = []
    if s.distanciaTotalM > 0 { p.append("\(Plan.metros(s.distanciaTotalM)) m") }
    if let m = s.duracionEstimadaMin { p.append("\(m) min") }
    p.append(Plan.nombreTipo(s.tipoSesion))
    if !s.origen.isEmpty { p.append(s.origen) }
    return p.joined(separator: " · ")
}
