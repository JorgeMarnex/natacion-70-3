import SwiftUI

/// Todas las semanas hasta la carrera con el ciclo 2 carga + 1 descarga (editable), tests y sesiones.
struct CalendarioView: View {
    @Environment(Store.self) private var store

    var body: some View {
        let hoy = Plan.hoy()
        let cfg = store.config
        let semanas = store.semanas
        let prevista = Plan.serieLargaPrevista(semanas)
        let sesiones = store.sesiones
        let meses = Dictionary(grouping: semanas) { String($0.lunes.prefix(7)) }.sorted { $0.key < $1.key }
        let primeraEspecifica = semanas.first { $0.fase == .especifica }?.lunes

        ScrollViewReader { proxy in
            List {
                Section {
                    HStack(spacing: 12) {
                        Cuenta(valor: "\(Plan.dias(desde: hoy, hasta: cfg.raceDate))", texto: "días para la carrera · \(Plan.corto(cfg.raceDate))")
                        Cuenta(valor: "\(max(0, Plan.dias(desde: hoy, hasta: cfg.baseEnd)))", texto: "días a fin del plan base · \(Plan.corto(cfg.baseEnd))")
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                } footer: {
                    VStack(alignment: .leading, spacing: 8) {
                        Flujo {
                            ForEach(Plan.TipoSemana.allCases, id: \.self) { Chip(texto: $0.nombre, color: .semana($0)) }
                        }
                        Text("Toca el tipo de semana para cambiarlo. El ciclo 2 carga + 1 descarga se recalcula a partir de cada cambio.")
                    }
                    .padding(.top, 8)
                }

                ForEach(meses, id: \.key) { mes, ws in
                    Section(nombreMes(mes)) {
                        ForEach(ws) { w in
                            if w.lunes == primeraEspecifica {
                                Label("\(Plan.corto(cfg.baseEnd)): fin del plan base → empieza la preparación específica", systemImage: "flag.checkered")
                                    .font(.footnote.weight(.semibold)).foregroundStyle(.orange)
                            }
                            FilaSemana(semana: w, hoy: hoy, sesiones: sesiones.filter { w.contiene($0.fecha) },
                                       tests: store.estado.cssTests.filter { w.contiene($0.fecha) },
                                       prevista: prevista[w.lunes], carrera: cfg.raceName)
                                .id(w.lunes)
                        }
                    }
                }
            }
            .navigationTitle("Calendario")
            .onAppear {
                if let actual = Plan.semana(semanas, de: hoy) { proxy.scrollTo(actual.lunes, anchor: .center) }
            }
        }
    }

    private func nombreMes(_ clave: String) -> String {
        guard let d = Plan.fecha(clave + "-01") else { return clave }
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.dateFormat = "LLLL yyyy"
        return f.string(from: d).capitalizedFirst
    }
}

private struct Cuenta: View {
    let valor: String
    let texto: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(valor).font(.system(size: 34, weight: .bold).monospacedDigit())
            Text(texto).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.tarjeta, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct FilaSemana: View {
    let semana: Plan.Semana
    let hoy: String
    let sesiones: [Sesion]
    let tests: [TestCSS]
    let prevista: (reps: Int, dist: Int)?
    let carrera: String

    @Environment(Store.self) private var store

    var body: some View {
        let actual = semana.contiene(hoy)
        let hechas = sesiones.filter(\.hecha).count
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(Color.semana(semana.tipo)).frame(width: 4)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("\(Plan.corto(semana.lunes)) – \(Plan.corto(semana.domingo))").font(.subheadline.weight(.semibold).monospacedDigit())
                    Text("S\(semana.indice + 1)").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Menu {
                        ForEach(Plan.TipoSemana.allCases, id: \.self) { t in
                            Button { store.tipoSemana(semana.lunes, t) } label: {
                                if t == semana.tipo { Label(t.nombre, systemImage: "checkmark") } else { Text(t.nombre) }
                            }
                        }
                        if semana.manual {
                            Divider()
                            Button("Automático (ciclo 2+1)") { store.tipoSemana(semana.lunes, nil) }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(semana.tipo.nombre + (semana.manual ? " ✎" : ""))
                            Image(systemName: "chevron.up.chevron.down").font(.caption2)
                        }
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Color.semana(semana.tipo).opacity(0.25), in: Capsule())
                    }
                    .accessibilityLabel("Tipo de semana: \(semana.tipo.nombre)")
                }
                Group {
                    var texto = Text("\(hechas)/\(semana.tipo.objetivo) sesiones")
                    if let prevista { texto = texto + Text(" · Serie larga: ") + Text(Plan.pasoTexto(prevista)).foregroundStyle(.primary).bold() }
                    if semana.fase == .carrera { texto = texto + Text(" · 🏁 ") + Text(carrera).foregroundStyle(.primary).bold() }
                    return texto
                }
                .font(.footnote).foregroundStyle(.secondary)
                if !sesiones.isEmpty || !tests.isEmpty {
                    Flujo {
                        ForEach(tests) { t in Chip(texto: "Test CSS \(Plan.texto(t.css))", color: .orange) }
                        ForEach(sesiones) { s in
                            NavigationLink(value: Ruta.sesion(s.id)) {
                                Chip(texto: "\(s.hecha ? "✓ " : "")\(diaCorto(s.fecha)) · \(s.titulo)", color: s.hecha ? .green : nil)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .opacity(semana.domingo < hoy ? 0.55 : 1)
        .listRowBackground(actual ? Color.accentColor.opacity(0.18) : nil)
    }

    private func diaCorto(_ f: String?) -> String {
        guard let f, let d = Plan.fecha(f) else { return "" }
        let fm = DateFormatter()
        fm.locale = Locale(identifier: "es_ES")
        fm.dateFormat = "EEE"
        return fm.string(from: d).replacingOccurrences(of: ".", with: "")
    }
}
