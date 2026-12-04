import SwiftUI

/// Editar una sesión: datos, material, notas, bloques y series. Para cambios grandes, como JSON.
struct EditarSesionView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var s: Sesion
    @State private var confirmarDescartar = false
    private let original: Sesion

    init(sesion: Sesion) {
        original = sesion
        _s = State(initialValue: sesion)
    }

    var body: some View {
        let suma = s.bloques.reduce(0) { $0 + $1.volumen }
        NavigationStack {
            Form {
                Section {
                    TextField("Título", text: $s.titulo)
                    DatePicker("Fecha", selection: fecha, displayedComponents: .date)
                    Picker("Tipo", selection: $s.tipoSesion) {
                        ForEach(Plan.tiposSesion, id: \.id) { Text($0.nombre).tag($0.id) }
                        if !Plan.tiposSesion.contains(where: { $0.id == s.tipoSesion }) {
                            Text(Plan.nombreTipo(s.tipoSesion)).tag(s.tipoSesion)
                        }
                    }
                    Picker("Semana", selection: $s.tipoSemana) {
                        Text("Sin indicar").tag("")
                        Text("Carga").tag("carga")
                        Text("Descarga").tag("descarga")
                        if !["", "carga", "descarga"].contains(s.tipoSemana) { Text(s.tipoSemana).tag(s.tipoSemana) }
                    }
                    LabeledContent("Origen") {
                        TextField("Origen", text: $s.origen, prompt: Text("Coach, Stamina…")).multilineTextAlignment(.trailing)
                    }
                    LabeledContent("Distancia total (m)") {
                        TextField("0", value: $s.distanciaTotalM, format: .number.grouping(.never))
                            .keyboardType(.numberPad).multilineTextAlignment(.trailing)
                    }
                    LabeledContent("Duración (min)") {
                        TextField("–", value: $s.duracionEstimadaMin, format: .number)
                            .keyboardType(.numberPad).multilineTextAlignment(.trailing)
                    }
                    Picker("Piscina", selection: $s.piscinaM) {
                        Text("25 m").tag(25)
                        Text("50 m").tag(50)
                        if ![25, 50].contains(s.piscinaM) { Text("\(s.piscinaM) m").tag(s.piscinaM) }
                    }
                    if suma > 0 && suma != s.distanciaTotalM {
                        Button("Usar la suma de las series: \(Plan.metros(suma)) m") { s.distanciaTotalM = suma }
                    }
                } header: {
                    Text("Datos")
                } footer: {
                    if store.enReloj(s.id).programada != nil {
                        Text("Está programada en el reloj: después de guardar, vuelve a programarla para que el reloj tenga los cambios.")
                    }
                }

                Section("Material") {
                    SelectorMaterial(material: $s.material)
                }

                Section("Notas del coach") {
                    TextField("Objetivo de la sesión y qué es lo más importante hoy", text: $s.notasCoach, axis: .vertical)
                        .lineLimit(3...12)
                }

                ForEach(Array(s.bloques.enumerated()), id: \.offset) { bi, b in
                    Section {
                        TextField("Nombre del bloque", text: textoBloque(bi, \.nombre)).font(.headline)
                        TextField("Objetivo del bloque", text: textoBloque(bi, \.objetivo), axis: .vertical)
                            .font(.callout).foregroundStyle(.secondary)
                        ForEach(Array(b.series.enumerated()), id: \.offset) { si, x in
                            NavigationLink {
                                EditarSerieView(serie: serie(bi, si))
                            } label: {
                                FilaSerieEditable(serie: x)
                            }
                            .contextMenu {
                                Button("Duplicar", systemImage: "plus.square.on.square") { s.bloques[bi].series.insert(x, at: si + 1) }
                                if si > 0 { Button("Subir", systemImage: "arrow.up") { s.bloques[bi].series.swapAt(si, si - 1) } }
                                if si < b.series.count - 1 { Button("Bajar", systemImage: "arrow.down") { s.bloques[bi].series.swapAt(si, si + 1) } }
                                Button("Borrar", systemImage: "trash", role: .destructive) { s.bloques[bi].series.remove(at: si) }
                            }
                        }
                        .onDelete { s.bloques[bi].series.remove(atOffsets: $0) }
                        Button {
                            s.bloques[bi].series.append(Serie(reps: 1, distanciaM: 100, descripcion: ""))
                        } label: {
                            Label("Añadir serie", systemImage: "plus")
                        }
                    } header: {
                        HStack {
                            Text("Bloque \(bi + 1) · \(b.volumen) m")
                            Spacer()
                            Menu {
                                if bi > 0 { Button("Subir bloque", systemImage: "arrow.up") { s.bloques.swapAt(bi, bi - 1) } }
                                if bi < s.bloques.count - 1 { Button("Bajar bloque", systemImage: "arrow.down") { s.bloques.swapAt(bi, bi + 1) } }
                                Button("Borrar bloque", systemImage: "trash", role: .destructive) { s.bloques.remove(at: bi) }
                            } label: {
                                Image(systemName: "ellipsis.circle").font(.body)
                            }
                            .accessibilityLabel("Opciones del bloque \(bi + 1)")
                        }
                    }
                }

                Section {
                    Button {
                        s.bloques.append(Bloque(nombre: "Bloque \(s.bloques.count + 1)", series: [Serie(reps: 1, distanciaM: 100, descripcion: "")]))
                    } label: {
                        Label("Añadir bloque", systemImage: "plus.rectangle.on.rectangle")
                    }
                } footer: {
                    Text("Mantén pulsada una serie para duplicarla, moverla o borrarla. Desliza para borrarla.")
                }

                Section {
                    NavigationLink("Editar como JSON") { EditorJSONView(sesion: $s) }
                } footer: {
                    Text("Para cambios grandes o para tocar las explicaciones del coach.")
                }
            }
            .navigationTitle("Editar sesión")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .interactiveDismissDisabled(s != original)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { if s != original { confirmarDescartar = true } else { dismiss() } }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { guardar() }
                        .disabled(s.titulo.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .confirmationDialog("¿Descartar los cambios?", isPresented: $confirmarDescartar, titleVisibility: .visible) {
                Button("Descartar cambios", role: .destructive) { dismiss() }
                Button("Seguir editando", role: .cancel) {}
            }
        }
    }

    private var fecha: Binding<Date> {
        Binding { s.fechaDate ?? .now } set: { s.fecha = Plan.texto(fecha: $0) }
    }

    private func textoBloque(_ bi: Int, _ campo: WritableKeyPath<Bloque, String>) -> Binding<String> {
        Binding {
            s.bloques[safe: bi]?[keyPath: campo] ?? ""
        } set: { v in
            if s.bloques.indices.contains(bi) { s.bloques[bi][keyPath: campo] = v }
        }
    }

    /// Enlace seguro: si la serie desaparece (borrada) mientras se edita, no rompe.
    private func serie(_ bi: Int, _ si: Int) -> Binding<Serie> {
        Binding {
            s.bloques[safe: bi]?.series[safe: si] ?? Serie(reps: 1, distanciaM: 0, descripcion: "")
        } set: { v in
            if s.bloques.indices.contains(bi), s.bloques[bi].series.indices.contains(si) { s.bloques[bi].series[si] = v }
        }
    }

    private func guardar() {
        var final = s
        final.titulo = final.titulo.trimmingCharacters(in: .whitespaces)
        if final.distanciaTotalM <= 0 { final.distanciaTotalM = final.bloques.reduce(0) { $0 + $1.volumen } }
        if let d = final.duracionEstimadaMin, d <= 0 { final.duracionEstimadaMin = nil }
        store.guardar(final)
        dismiss()
    }
}

private struct FilaSerieEditable: View {
    let serie: Serie
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(serie.volumenTexto).font(.subheadline.weight(.semibold).monospacedDigit())
                if !serie.zona.isEmpty { Text(serie.zona).font(.caption.bold()).foregroundStyle(Color.zona(serie.zona)) }
                if serie.registrarTiempos { Image(systemName: "stopwatch").font(.caption).foregroundStyle(.secondary) }
            }
            Text(serie.descripcion.isEmpty ? "Sin descripción" : serie.descripcion)
                .font(.footnote).foregroundStyle(.secondary).lineLimit(2)
            let extra = [serie.descansoS > 0 ? "descanso \(serie.descansoS)″" : nil,
                         serie.material.isEmpty ? nil : serie.material.joined(separator: ", ")].compactMap { $0 }
            if !extra.isEmpty { Text(extra.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary) }
        }
    }
}

/// Casillas con el material de la guía (y cualquier otro que ya tenga la sesión).
struct SelectorMaterial: View {
    @Binding var material: [String]

    var body: some View {
        let opciones = Guia.shared.material + material.filter { !Guia.shared.material.contains($0) }
        ForEach(opciones, id: \.self) { m in
            Toggle(m.capitalizedFirst, isOn: Binding {
                material.contains(m)
            } set: { on in
                if on { if !material.contains(m) { material.append(m) } } else { material.removeAll { $0 == m } }
            })
        }
    }
}

/// Una serie: volumen, descanso, intensidad, material, tiempos y ejercicio de la guía.
struct EditarSerieView: View {
    @Binding var serie: Serie

    private static let zonas = ["Z1", "Z2", "Z3", "Z4", "Z5", "Z1-Z2", "Z2-Z3", "Z3-Z4", "Z4-Z5", "Z2-Z4"]

    var body: some View {
        Form {
            Section {
                LabeledContent("Repeticiones") {
                    Stepper("\(serie.reps)", value: $serie.reps, in: 1...99).fixedSize()
                }
                LabeledContent("Distancia (m)") {
                    TextField("100", value: $serie.distanciaM, format: .number.grouping(.never))
                        .keyboardType(.numberPad).multilineTextAlignment(.trailing)
                }
                LabeledContent("Descanso (s)") {
                    TextField("0", value: $serie.descansoS, format: .number)
                        .keyboardType(.numberPad).multilineTextAlignment(.trailing)
                }
                TextField("Descripción", text: $serie.descripcion, prompt: Text("Ej.: Patada lateral 25 dcha + 25 izda"), axis: .vertical)
            } footer: {
                Text("Volumen: \(serie.volumenTexto)")
            }

            Section {
                Picker("Zona", selection: $serie.zona) {
                    Text("Sin zona").tag("")
                    ForEach(Self.zonas, id: \.self) { Text($0).tag($0) }
                    if !serie.zona.isEmpty && !Self.zonas.contains(serie.zona) { Text(serie.zona).tag(serie.zona) }
                }
                LabeledContent("RPE") {
                    TextField("Ej.: 5-6", text: Binding { serie.rpe ?? "" } set: { serie.rpe = $0.isEmpty ? nil : $0 })
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("Ritmo /100 m") {
                    HStack(spacing: 4) {
                        TextField("2:18", text: ritmo(0)).multilineTextAlignment(.trailing).frame(width: 64)
                        Text("–").foregroundStyle(.secondary)
                        TextField("2:22", text: ritmo(1)).frame(width: 64)
                    }
                    .keyboardType(.numbersAndPunctuation)
                }
                Toggle("Apuntar el tiempo de cada repetición", isOn: $serie.registrarTiempos)
            } header: {
                Text("Intensidad")
            } footer: {
                Text("Si dejas el ritmo vacío, la app lo calcula con tu CSS y la zona. Las series con tiempos aparecen en Registrar y en Progreso.")
            }

            Section("Material de esta serie") {
                SelectorMaterial(material: $serie.material)
            }

            Section {
                NavigationLink {
                    ElegirEjercicios(ids: $serie.ejercicio)
                } label: {
                    LabeledContent("Ejercicio de la guía", value: nombresEjercicios)
                }
                if serie.explicacion != nil {
                    Label("Tiene la explicación del coach. Se conserva; para cambiarla, usa «Editar como JSON».", systemImage: "text.bubble")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            } footer: {
                Text("Si no eliges ninguno, la app lo deduce de la descripción.")
            }
        }
        .navigationTitle(serie.descripcion.isEmpty ? "Serie" : serie.volumenTexto)
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
    }

    private var nombresEjercicios: String {
        let n = serie.ejercicio.compactMap { id in Guia.shared.ejercicios.first { $0.id == id }?.nombre }
        return n.isEmpty ? "Automático" : n.joined(separator: ", ")
    }

    private func ritmo(_ i: Int) -> Binding<String> {
        Binding {
            serie.ritmoObjetivo100m[safe: i] ?? ""
        } set: { v in
            var r = serie.ritmoObjetivo100m
            while r.count <= i { r.append("") }
            r[i] = v.trimmingCharacters(in: .whitespaces)
            while r.last == "" { r.removeLast() }
            serie.ritmoObjetivo100m = r
        }
    }
}

private struct ElegirEjercicios: View {
    @Binding var ids: [String]

    var body: some View {
        List(Guia.shared.ejercicios) { e in
            Button {
                if ids.contains(e.id) { ids.removeAll { $0 == e.id } } else { ids.append(e.id) }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(e.nombre).foregroundStyle(Color.primary)
                        Text(e.paraQue).font(.caption).foregroundStyle(Color.secondary).lineLimit(2)
                    }
                    Spacer()
                    if ids.contains(e.id) { Image(systemName: "checkmark").foregroundStyle(Color.accentColor).bold() }
                }
            }
        }
        .navigationTitle("Ejercicio de la guía")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// La sesión como JSON (mismo formato que manda el coach), para cambios grandes.
struct EditorJSONView: View {
    @Binding var sesion: Sesion
    @Environment(\.dismiss) private var dismiss
    @State private var texto = ""
    @State private var error: String?

    var body: some View {
        TextEditor(text: $texto)
            .font(.system(.footnote, design: .monospaced))
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .padding(.horizontal, 8)
            .navigationTitle("JSON")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Aplicar") { aplicar() } }
            }
            .onAppear { texto = Self.json(sesion) }
            .alert("JSON no válido", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(error ?? "") }
    }

    /// Sin id ni registro: el registro no se edita aquí y se conserva aparte.
    static func json(_ s: Sesion) -> String {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        guard let data = try? enc.encode(SinRegistro(s: s)) else { return "{}" }
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    private struct SinRegistro: Encodable {
        let s: Sesion
        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: Sesion.CodingKeys.self)
            try c.encodeIfPresent(s.fecha, forKey: .fecha)
            if !s.tipoSemana.isEmpty { try c.encode(s.tipoSemana, forKey: .tipoSemana) }
            try c.encode(s.tipoSesion, forKey: .tipoSesion)
            try c.encode(s.origen, forKey: .origen)
            try c.encode(s.titulo, forKey: .titulo)
            try c.encode(s.distanciaTotalM, forKey: .distanciaTotalM)
            try c.encodeIfPresent(s.duracionEstimadaMin, forKey: .duracionEstimadaMin)
            try c.encode(s.piscinaM, forKey: .piscinaM)
            try c.encode(s.material, forKey: .material)
            try c.encode(s.notasCoach, forKey: .notasCoach)
            try c.encode(s.bloques, forKey: .bloques)
            if !s.appleWatch.isEmpty { try c.encode(s.appleWatch, forKey: .appleWatch) }
        }
    }

    private func aplicar() {
        // El teclado de iOS cambia las comillas rectas por tipográficas.
        let limpio = texto.replacingOccurrences(of: "“", with: "\"").replacingOccurrences(of: "”", with: "\"")
            .replacingOccurrences(of: "„", with: "\"")
        do {
            var nueva = try Store.decoder.decode(Sesion.self, from: Data(limpio.utf8))
            nueva.id = sesion.id
            nueva.resultado = sesion.resultado
            sesion = nueva
            dismiss()
        } catch let e as DecodingError {
            switch e {
            case .dataCorrupted(let c): error = (c.underlyingError as NSError?)?.userInfo[NSDebugDescriptionErrorKey] as? String ?? c.debugDescription
            default: error = "\(e)"
            }
        } catch {
            self.error = error.localizedDescription
        }
    }
}
