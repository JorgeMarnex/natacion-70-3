import Charts
import SwiftUI

/// Progreso: ritmo en la serie principal, brazadas, metros por semana, CSS, serie larga y molestias.
struct ProgresoView: View {
    @Environment(Store.self) private var store

    private struct Punto: Identifiable {
        let id = UUID()
        let fecha: Date
        let valor: Double
        var etiqueta = ""
    }

    var body: some View {
        let hoy = Plan.hoy()
        let hechas = store.sesiones.filter { $0.hecha && $0.fecha != nil }
        let semanas = store.semanas
        let prevista = Plan.serieLargaPrevista(semanas)
        let test = store.testActual
        let ritmos: [Punto] = hechas.compactMap { s in
            guard let r = Plan.ritmoPrincipal(s), let f = s.fechaDate else { return nil }
            return Punto(fecha: f, valor: r, etiqueta: s.titulo)
        }
        let metros = hechas.reduce(0) { $0 + $1.distancia }

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    Dato("Sesiones hechas", "\(hechas.count)")
                    Dato("Metros nadados", Plan.metros(metros))
                    Dato("CSS actual", test.map { "\(Plan.texto($0.css))/100" } ?? "–", detalle: test.map { "test del \(Plan.corto($0.fecha))" })
                    Dato("Mejor media en principal", ritmos.map(\.valor).min().map { "\(Plan.texto($0))/100" } ?? "–")
                }

                grafico("Ritmo medio en la serie principal", "Media por 100 m de las series cronometradas. Más arriba = más rápido; las líneas son los límites de tu Z2.",
                        vacio: ritmos.isEmpty ? "Registra los tiempos de tu primera serie principal para ver la evolución." : nil) {
                    let z2 = test.flatMap { Plan.zonas(css: $0.css).first { $0.id == "Z2" } }
                    Chart {
                        if let z2, let a = z2.rapido, let b = z2.lento {
                            RuleMark(y: .value("Z2 rápido", a)).foregroundStyle(Color.zona("Z2").opacity(0.6)).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            RuleMark(y: .value("Z2 lento", b)).foregroundStyle(Color.zona("Z2").opacity(0.6)).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        }
                        ForEach(ritmos) { p in
                            LineMark(x: .value("Fecha", p.fecha), y: .value("Ritmo", p.valor)).foregroundStyle(Color.accentColor)
                            PointMark(x: .value("Fecha", p.fecha), y: .value("Ritmo", p.valor)).foregroundStyle(Color.accentColor)
                        }
                    }
                    .chartYScale(domain: .automatic(includesZero: false, reversed: true))
                    .chartYAxis { ejeTiempo }
                    .chartXAxis { ejeFechas }
                }

                let brazadas: [Punto] = hechas.compactMap { s in
                    guard let b = s.resultado.brazadasPorLargo, let f = s.fechaDate else { return nil }
                    return Punto(fecha: f, valor: b)
                }
                grafico("Brazadas por largo", "Menos brazadas al mismo ritmo = más eficiencia.",
                        vacio: brazadas.isEmpty ? "Apunta las brazadas por largo al registrar (o rellénalo con el reloj)." : nil) {
                    Chart(brazadas) { p in
                        LineMark(x: .value("Fecha", p.fecha), y: .value("Brazadas", p.valor)).foregroundStyle(Color.accentColor)
                        PointMark(x: .value("Fecha", p.fecha), y: .value("Brazadas", p.valor)).foregroundStyle(Color.accentColor)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .chartXAxis { ejeFechas }
                }

                let visibles = Array(semanas.filter { $0.lunes <= Plan.sumar(Plan.lunes(de: hoy), dias: 7) }.suffix(26))
                grafico("Metros por semana", "Color según el tipo de semana.", vacio: nil) {
                    Chart(visibles) { w in
                        let m = hechas.filter { w.contiene($0.fecha) }.reduce(0) { $0 + $1.distancia }
                        BarMark(x: .value("Semana", Plan.fecha(w.lunes) ?? .now, unit: .weekOfYear), y: .value("Metros", m))
                            .foregroundStyle(by: .value("Tipo", w.tipo.nombre))
                            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 3, topTrailingRadius: 3))
                    }
                    .chartForegroundStyleScale(domain: Plan.TipoSemana.allCases.map(\.nombre), range: Plan.TipoSemana.allCases.map(Color.semana))
                    .chartYScale(domain: 0...max(4000, Double(visibles.map { w in hechas.filter { w.contiene($0.fecha) }.reduce(0) { $0 + $1.distancia } }.max() ?? 0)))
                    .chartXAxis { ejeFechas }
                    .chartLegend(position: .top, alignment: .leading)
                }

                let css: [Punto] = store.estado.cssTests.sorted { $0.fecha < $1.fecha }.compactMap { t in
                    Plan.fecha(t.fecha).map { Punto(fecha: $0, valor: t.css) }
                }
                grafico("Evolución del CSS", "Más arriba = más rápido.", vacio: css.isEmpty ? "Sin tests todavía." : nil) {
                    Chart(css) { p in
                        LineMark(x: .value("Fecha", p.fecha), y: .value("CSS", p.valor)).foregroundStyle(Color.accentColor)
                        PointMark(x: .value("Fecha", p.fecha), y: .value("CSS", p.valor)).foregroundStyle(Color.accentColor)
                            .annotation(position: .top) { Text(Plan.texto(p.valor)).font(.caption2.monospacedDigit()) }
                    }
                    .chartYScale(domain: .automatic(includesZero: false, reversed: true))
                    .chartYAxis { ejeTiempo }
                    .chartXAxis { ejeFechas }
                }

                serieLarga(hechas: hechas, semanas: semanas, prevista: prevista)
                molestias(hechas)
            }
            .padding()
        }
        .navigationTitle("Progreso")
    }

    // MARK: Serie larga

    @ViewBuilder
    private func serieLarga(hechas: [Sesion], semanas: [Plan.Semana], prevista: [String: (reps: Int, dist: Int)]) -> some View {
        let plan: [Punto] = semanas.compactMap { w in
            guard let p = prevista[w.lunes], let f = Plan.fecha(w.lunes) else { return nil }
            return Punto(fecha: f, valor: Double(p.dist), etiqueta: Plan.pasoTexto(p))
        }
        let resistencia = hechas.filter { $0.tipoSesion == "resistencia" }
        let real: [Punto] = resistencia.compactMap { s in
            guard let m = Plan.seriePrincipal(s), let f = s.fechaDate else { return nil }
            let x = s.bloques[m.bloque].series[m.serie]
            return Punto(fecha: f, valor: Double(x.distanciaM), etiqueta: "\(x.reps)x\(x.distanciaM)")
        }
        grafico("Serie larga: plan frente a real", "Distancia de cada repetición en la serie principal de resistencia. Naranja discontinuo: plan; puntos azules: hecho.", vacio: nil) {
            Chart {
                ForEach(plan) { p in
                    LineMark(x: .value("Fecha", p.fecha), y: .value("Metros", p.valor), series: .value("Serie", "Plan"))
                        .interpolationMethod(.stepEnd)
                        .foregroundStyle(Color.planificado)
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 4]))
                }
                ForEach(real) { p in
                    PointMark(x: .value("Fecha", p.fecha), y: .value("Metros", p.valor)).foregroundStyle(Color.accentColor).symbolSize(70)
                }
                if let fin = Plan.fecha(store.config.baseEnd) {
                    RuleMark(x: .value("Fin base", fin)).foregroundStyle(.secondary).lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
                        .annotation(position: .top, alignment: .leading) { Text("Fin base").font(.caption2).foregroundStyle(.secondary) }
                }
            }
            .chartXAxis { ejeFechas }
            .frame(height: 220)
        }

        Tarjeta {
            ForEach(Array(Plan.progresion.enumerated()), id: \.offset) { _, p in
                VStack(alignment: .leading, spacing: 6) {
                    (Text(p.nombre).bold() + Text(p.nota.isEmpty ? "" : " · \(p.nota)").foregroundStyle(.secondary)).font(.subheadline)
                    ForEach(Array(p.pasos.enumerated()), id: \.offset) { _, paso in
                        let ws = semanas.filter { w in
                            guard let x = prevista[w.lunes] else { return false }
                            return x == paso && w.domingo >= p.desde && w.lunes <= p.hasta
                        }
                        let hechos = resistencia.filter { s in
                            guard let m = Plan.seriePrincipal(s) else { return false }
                            let x = s.bloques[m.bloque].series[m.serie]
                            return x.reps == paso.reps && x.distanciaM == paso.dist
                        }
                        HStack(alignment: .top) {
                            Text(Plan.pasoTexto(paso)).font(.callout.bold()).frame(width: 120, alignment: .leading)
                            Text(ws.isEmpty ? "–" : "\(Plan.corto(ws[0].lunes))\(ws.count > 1 ? " – \(Plan.corto(ws.last!.domingo))" : "")")
                                .font(.footnote).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                            if hechos.isEmpty {
                                Text("pendiente").font(.footnote).foregroundStyle(.secondary)
                            } else {
                                VStack(alignment: .trailing) {
                                    ForEach(hechos) { s in
                                        Text("✓ \(Plan.corto(s.fecha ?? ""))\(Plan.ritmoPrincipal(s).map { " · \(Plan.texto($0))" } ?? "")")
                                            .font(.footnote.monospacedDigit()).foregroundStyle(.green)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    // MARK: Molestias

    @ViewBuilder
    private func molestias(_ hechas: [Sesion]) -> some View {
        let items = Array(hechas.filter { $0.resultado.hombro > 0 || !$0.resultado.molestias.isEmpty }.reversed())
        Titulo("Molestias")
        Tarjeta {
            if items.isEmpty {
                Text("Sin molestias registradas 👍").foregroundStyle(.secondary)
            }
            ForEach(items) { s in
                HStack(alignment: .top) {
                    Text(Plan.corto(s.fecha ?? "")).font(.footnote).frame(width: 52, alignment: .leading)
                    Text("\(s.resultado.hombro >= 2 ? "⚠️ " : "")\(Plan.hombro[min(max(s.resultado.hombro, 0), 3)])")
                        .font(.footnote.bold()).frame(width: 96, alignment: .leading)
                    Text(s.resultado.molestias + (s.material.contains("palas") ? " (sesión con palas)" : ""))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: Piezas

    private func grafico<C: View>(_ titulo: String, _ subtitulo: String, vacio: String?, @ViewBuilder contenido: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Titulo(titulo)
            Text(subtitulo).font(.footnote).foregroundStyle(.secondary)
            Tarjeta {
                if let vacio {
                    Text(vacio).foregroundStyle(.secondary).frame(maxWidth: .infinity, minHeight: 80)
                } else {
                    contenido().frame(minHeight: 180)
                }
            }
        }
    }

    private var ejeTiempo: some AxisContent {
        AxisMarks(position: .leading) { v in
            AxisGridLine().foregroundStyle(Color.white.opacity(0.1))
            AxisValueLabel { if let s = v.as(Double.self) { Text(Plan.texto(s)).font(.caption2.monospacedDigit()) } }
        }
    }

    private var ejeFechas: some AxisContent {
        AxisMarks(values: .automatic(desiredCount: 5)) { _ in
            AxisGridLine().foregroundStyle(Color.white.opacity(0.06))
            AxisValueLabel(format: .dateTime.day().month(.abbreviated).locale(Locale(identifier: "es_ES")))
        }
    }
}

private struct Dato: View {
    let titulo: String
    let valor: String
    var detalle: String?

    init(_ titulo: String, _ valor: String, detalle: String? = nil) {
        self.titulo = titulo; self.valor = valor; self.detalle = detalle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titulo).font(.footnote).foregroundStyle(.secondary)
            Text(valor).font(.title2.bold().monospacedDigit()).minimumScaleFactor(0.7).lineLimit(1)
            Text(detalle ?? " ").font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.tarjeta, in: RoundedRectangle(cornerRadius: 16))
    }
}
