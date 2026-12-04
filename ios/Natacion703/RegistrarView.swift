import SwiftUI

/// Registro de una sesión: tiempos de cada repetición, brazadas, metros, RPE, hombro y notas.
/// Se puede rellenar con el entreno de natación del Apple Watch (Salud).
struct RegistrarView: View {
    let id: String

    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var cargado = false
    @State private var tiempos: [String: [String]] = [:]
    @State private var brazadas = ""
    @State private var distancia = ""
    @State private var rpe: Int?
    @State private var hombro = 0
    @State private var molestias = ""
    @State private var sensaciones = ""
    @State private var notas = ""

    @State private var buscando = false
    @State private var nados: [NadoReloj] = []
    @State private var elegirNado = false
    @State private var aviso: String?
    @State private var rellenado: String?

    private let salud = SaludService()

    var body: some View {
        if let s = store.sesion(id) {
            formulario(s)
        } else {
            ContentUnavailableView("Sesión no encontrada", systemImage: "questionmark.circle")
        }
    }

    private func formulario(_ s: Sesion) -> some View {
        let refs = Plan.seriesCronometradas(s)
        let zonas = store.zonas(en: s.fecha)
        return Form {
            Section {
                Text(s.titulo).font(.headline)
                Button {
                    Task { await buscarEnReloj(s) }
                } label: {
                    HStack {
                        Label("Rellenar con el entreno del reloj", systemImage: "applewatch")
                        Spacer()
                        if buscando { ProgressView() }
                    }
                }
                .disabled(buscando)
                if let rellenado {
                    Text(rellenado).font(.footnote).foregroundStyle(.secondary)
                }
            } footer: {
                Text("Lee de Salud el entreno de natación de ese día: metros, el tiempo de cada repetición (a partir de los largos que detecta el reloj) y las brazadas por largo. Revísalo antes de guardar.")
            }

            ForEach(refs, id: \.self) { ref in
                let serie = s.bloques[ref.bloque].series[ref.serie]
                let ritmo = Plan.ritmo(serie, zonas: zonas)
                Section {
                    ForEach(0..<serie.reps, id: \.self) { k in
                        HStack {
                            Text("#\(k + 1)").foregroundStyle(.secondary).frame(width: 34, alignment: .leading)
                            TextField("m:ss", text: binding(ref.clave, k, reps: serie.reps))
                                .keyboardType(.decimalPad)
                                .font(.title3.monospacedDigit())
                                .foregroundStyle(valido(tiempos[ref.clave]?[safe: k]) ? Color.primary : Color.red)
                            if let o = Plan.objetivoPorRep(serie, ritmo), serie.distanciaM >= 100 {
                                Text(o).font(.footnote.monospacedDigit()).foregroundStyle(.secondary)
                            }
                        }
                    }
                    if let resumen = resumenTiempos(ref.clave, distancia: serie.distanciaM) {
                        Text(resumen).font(.callout.monospacedDigit())
                    }
                } header: {
                    HStack {
                        Text("\(s.bloques[ref.bloque].nombre): \(serie.reps)×\(serie.distanciaM)")
                        Spacer()
                        if let ritmo { Text("\(ritmo.etiqueta)/100") }
                    }
                } footer: {
                    Text("Tiempo de cada repetición. Vale 658 o 6.58 para 6:58.")
                }
            }

            Section("Sesión") {
                LabeledContent("Brazadas por largo") {
                    TextField("–", text: $brazadas).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                }
                LabeledContent("Metros nadados") {
                    TextField("\(s.distancia)", text: $distancia).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Esfuerzo percibido global (RPE)").font(.subheadline).foregroundStyle(.secondary)
                    SelectorRPE(valor: $rpe)
                }
                .padding(.vertical, 4)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Molestias en el hombro").font(.subheadline).foregroundStyle(.secondary)
                    Picker("Hombro", selection: $hombro) {
                        ForEach(Plan.hombro.indices, id: \.self) { Text(Plan.hombro[$0]).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.vertical, 4)
            }

            Section("Notas") {
                TextField("Molestias (dónde, cuándo: ¿con palas?)", text: $molestias, axis: .vertical)
                TextField("Sensaciones", text: $sensaciones, axis: .vertical).lineLimit(2...6)
                TextField("Notas", text: $notas, axis: .vertical).lineLimit(2...6)
            }

            Section {
                Button {
                    guardar(s)
                } label: {
                    Text("Guardar y marcar como hecha").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                if s.hecha {
                    Button("Marcar como no hecha", role: .destructive) {
                        var c = s
                        c.resultado.completada = false
                        store.guardar(c)
                        dismiss()
                    }
                }
            }
        }
        .navigationTitle("Registrar")
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("OK") {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
                .bold()
            }
        }
        .onAppear { if !cargado { cargar(s) } }
        .confirmationDialog("¿Qué entreno del reloj es?", isPresented: $elegirNado, titleVisibility: .visible) {
            ForEach(nados) { n in
                Button("\(Plan.conHora(n.inicio)) · \(n.distancia.map { "\(Int($0)) m" } ?? "\(Int(n.duracion / 60)) min")") {
                    aplicar(n, s)
                }
            }
        }
        .alert(aviso ?? "", isPresented: Binding(get: { aviso != nil }, set: { if !$0 { aviso = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }

    // MARK: Estado

    private func cargar(_ s: Sesion) {
        let r = s.resultado
        tiempos = r.tiempos
        brazadas = r.brazadasPorLargo.map { $0.truncatingRemainder(dividingBy: 1) == 0 ? String(Int($0)) : String($0) } ?? ""
        distancia = r.distanciaRealM.map(String.init) ?? ""
        rpe = r.rpeGlobal
        hombro = r.hombro
        molestias = r.molestias
        sensaciones = r.sensaciones
        notas = r.notas
        cargado = true
    }

    private func binding(_ clave: String, _ k: Int, reps: Int) -> Binding<String> {
        Binding {
            tiempos[clave]?[safe: k] ?? ""
        } set: { v in
            var lista = tiempos[clave] ?? []
            while lista.count < reps { lista.append("") }
            lista[k] = v
            tiempos[clave] = lista
        }
    }

    private func valido(_ t: String?) -> Bool {
        guard let t, !t.isEmpty else { return true }
        return (Plan.segundos(t) ?? 0) > 0
    }

    private func resumenTiempos(_ clave: String, distancia: Int) -> String? {
        let ok = (tiempos[clave] ?? []).compactMap(Plan.segundos).filter { $0 > 0 }
        guard !ok.isEmpty, distancia > 0 else { return nil }
        let media = ok.reduce(0, +) / Double(ok.count * distancia) * 100
        var t = "Media: \(Plan.texto(media))/100 · " + ok.map { Plan.texto($0) }.joined(separator: " · ")
        if ok.count > 1, let mx = ok.max(), let mn = ok.min() { t += " (dif. \(Int((mx - mn).rounded())) s)" }
        return t
    }

    private func guardar(_ s: Sesion) {
        var c = s
        var limpios: [String: [String]] = [:]
        for (k, lista) in tiempos {
            var l = lista.map { t -> String in
                guard let sec = Plan.segundos(t), sec > 0 else { return "" }
                return Plan.texto(sec)
            }
            while l.last == "" { l.removeLast() }
            if !l.isEmpty { limpios[k] = l }
        }
        c.resultado.completada = true
        c.resultado.tiempos = limpios
        c.resultado.brazadasPorLargo = Double(brazadas.replacingOccurrences(of: ",", with: "."))
        c.resultado.distanciaRealM = Int(distancia)
        c.resultado.rpeGlobal = rpe
        c.resultado.hombro = hombro
        c.resultado.molestias = molestias.trimmingCharacters(in: .whitespacesAndNewlines)
        c.resultado.sensaciones = sensaciones.trimmingCharacters(in: .whitespacesAndNewlines)
        c.resultado.notas = notas.trimmingCharacters(in: .whitespacesAndNewlines)
        store.guardar(c)
        dismiss()
    }

    // MARK: Apple Watch (Salud)

    private func buscarEnReloj(_ s: Sesion) async {
        guard salud.disponible else { aviso = "Salud no está disponible en este dispositivo."; return }
        buscando = true
        defer { buscando = false }
        do {
            try await salud.pedirPermiso()
            let dia = Calendar.current.startOfDay(for: s.fechaDate ?? .now)
            let desde = Calendar.current.date(byAdding: .day, value: -1, to: dia)!
            let hasta = Calendar.current.date(byAdding: .day, value: 2, to: dia)!
            let encontrados = try await salud.nados(desde: desde, hasta: hasta)
            let mismoDia = encontrados.filter { Calendar.current.isDate($0.inicio, inSameDayAs: dia) }
            if mismoDia.count == 1 {
                aplicar(mismoDia[0], s)
            } else if encontrados.isEmpty {
                aviso = "No hay entrenos de natación en Salud cerca del \(Plan.largo(s.fecha).lowercased()). Si lo hiciste con el reloj, revisa que la app tenga permiso en Ajustes → Salud → Acceso a datos y dispositivos → Natación 70.3."
            } else {
                nados = mismoDia.isEmpty ? encontrados : mismoDia
                elegirNado = true
            }
        } catch {
            aviso = "No se pudo leer Salud: \(error.localizedDescription)"
        }
    }

    private func aplicar(_ n: NadoReloj, _ s: Sesion) {
        let refs = Plan.seriesCronometradas(s)
        let series = refs.map { r -> (clave: String, reps: Int, distancia: Int) in
            let x = s.bloques[r.bloque].series[r.serie]
            return (r.clave, x.reps, x.distanciaM)
        }
        let r = RellenoReloj.calcular(n, series: series, piscina: s.piscinaM)
        var partes: [String] = []
        for (k, ts) in r.tiempos {
            tiempos[k] = ts.map { Plan.texto($0) }
        }
        if !r.tiempos.isEmpty { partes.append("tiempos de \(r.tiempos.count == 1 ? "la serie" : "\(r.tiempos.count) series")") }
        if let d = r.distancia { distancia = String(d); partes.append("\(d) m") }
        if let b = r.brazadasPorLargo { brazadas = String(b); partes.append("\(b) brazadas por largo") }
        var texto = partes.isEmpty ? "El entreno del reloj no tiene datos de largos." : "Rellenado desde el reloj: " + partes.joined(separator: ", ") + "."
        if !r.sinEncontrar.isEmpty, !n.largos.isEmpty {
            texto += " No encontré tramos que encajen con \(r.sinEncontrar.count == 1 ? "una serie" : "\(r.sinEncontrar.count) series"): apúntalos a mano."
        }
        rellenado = texto
    }
}

struct SelectorRPE: View {
    @Binding var valor: Int?
    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...10, id: \.self) { n in
                Button {
                    valor = valor == n ? nil : n
                } label: {
                    Text("\(n)").font(.headline.monospacedDigit())
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(valor == n ? Color.accentColor : Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(valor == n ? Color.white : Color.primary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("RPE \(n)")
                .accessibilityAddTraits(valor == n ? .isSelected : [])
            }
        }
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}
