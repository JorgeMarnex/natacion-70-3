import SwiftUI

extension Plan {
    /// Una línea por serie, como en la web: "4x50 patada lateral 15"" → 4 × 50 m, descanso 15 s.
    /// Entiende "x" o "×", descanso en " '' s o seg (también comillas tipográficas) y la zona (Z2, Z2-Z4).
    static func series(deTexto texto: String) -> [Serie] {
        let linea = try! Regex(#"^(?:(\d+)\s*[x×]\s*)?(\d+)\s*m?\b\s*(.*)$"#).ignoresCase()
        let descanso = try! Regex(#"(\d+)\s*(?:["“”″]|''|’’|s\b|seg)"#).ignoresCase()
        let zona = try! Regex(#"\bZ[1-5](?:-Z[1-5])?\b"#).ignoresCase()
        return texto.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .map { l in
                guard let m = try? linea.wholeMatch(in: l) else { return Serie(reps: 1, distanciaM: 0, descripcion: l) }
                let reps = m.output[1].substring.flatMap { Int($0) } ?? 1
                let dist = m.output[2].substring.flatMap { Int($0) } ?? 0
                var desc = String(m.output[3].substring ?? "")
                var segundos = 0
                if let r = try? descanso.firstMatch(in: desc) {
                    segundos = r.output[1].substring.flatMap { Int($0) } ?? 0
                    desc.removeSubrange(r.range)
                    desc = desc.trimmingCharacters(in: .whitespaces)
                }
                let z = (try? zona.firstMatch(in: desc)).map { String(desc[$0.range]).uppercased() } ?? ""
                return Serie(reps: max(1, reps), distanciaM: dist, descripcion: desc, descansoS: segundos, zona: z)
            }
    }
}

/// Sesión nueva sencilla (Stamina u otra). Las del coach se pegan como JSON.
struct NuevaSesionView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss

    @State private var fecha = Date.now
    @State private var origen = "Stamina"
    @State private var titulo = ""
    @State private var tipo = "tecnica"
    @State private var distancia: Int? = 2000
    @State private var duracion: Int? = 50
    @State private var contenido = ""
    @State private var comoPlantilla = false

    private static let origenes = ["Stamina", "Coach", "Otra"]

    var body: some View {
        let series = Plan.series(deTexto: contenido)
        let suma = series.reduce(0) { $0 + $1.reps * $1.distanciaM }
        NavigationStack {
            Form {
                Section {
                    DatePicker("Fecha", selection: $fecha, displayedComponents: .date)
                    Picker("Origen", selection: $origen) {
                        ForEach(Self.origenes, id: \.self) { Text($0) }
                    }
                    TextField("Título", text: $titulo, prompt: Text("Ej.: Flotación relajada"))
                    if origen == "Stamina" {
                        Menu {
                            ForEach(Guia.shared.stamina, id: \.self) { n in Button(n) { titulo = n } }
                        } label: {
                            Label("Elegir sesión de Stamina", systemImage: "list.bullet")
                        }
                    }
                    Picker("Tipo", selection: $tipo) {
                        ForEach(Plan.tiposSesion, id: \.id) { Text($0.nombre).tag($0.id) }
                    }
                } footer: {
                    Text("Para sesiones de la app Stamina u otras sencillas. Las del coach, mejor pégalas como JSON en Sesiones.")
                }

                Section {
                    LabeledContent("Distancia (m)") {
                        TextField("2000", value: $distancia, format: .number.grouping(.never))
                            .keyboardType(.numberPad).multilineTextAlignment(.trailing)
                    }
                    LabeledContent("Duración (min)") {
                        TextField("50", value: $duracion, format: .number)
                            .keyboardType(.numberPad).multilineTextAlignment(.trailing)
                    }
                    if suma > 0 && suma != distancia {
                        Button("Usar la suma de las series: \(Plan.metros(suma)) m") { distancia = suma }
                    }
                }

                Section {
                    TextEditor(text: $contenido)
                        .font(.body.monospaced())
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .frame(minHeight: 120)
                    ForEach(Array(series.enumerated()), id: \.offset) { _, x in
                        HStack(alignment: .firstTextBaseline) {
                            Text(x.volumenTexto).font(.subheadline.weight(.semibold).monospacedDigit())
                            Text(x.descripcion.isEmpty ? "–" : x.descripcion).font(.subheadline)
                            Spacer()
                            if !x.zona.isEmpty { Text(x.zona).font(.caption.bold()).foregroundStyle(Color.zona(x.zona)) }
                            if x.descansoS > 0 { Text("\(x.descansoS)″").font(.caption).foregroundStyle(.secondary) }
                        }
                    }
                } header: {
                    Text("Contenido")
                } footer: {
                    Text("Una línea por serie, p. ej. «300 calentamiento suave», «4x50 técnica catch-up 15\"», «8x100 Z2 20\"». Si lo dejas vacío, se crea una sola serie con la distancia total.")
                }

                Section {
                    Toggle("Guardar también como plantilla", isOn: $comoPlantilla)
                } footer: {
                    Text("Las plantillas sirven para las sesiones que se repiten: luego las añades a otro día desde Sesiones → + → Plantillas.")
                }
            }
            .navigationTitle("Nueva sesión")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Crear") { crear(series) }
                        .disabled(titulo.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func crear(_ series: [Serie]) {
        let dist = distancia ?? 0
        var s = Sesion(fecha: Plan.texto(fecha: fecha), titulo: titulo.trimmingCharacters(in: .whitespaces), tipoSesion: tipo,
                       bloques: [Bloque(nombre: "Sesión", series: series.isEmpty
                                        ? [Serie(reps: 1, distanciaM: dist, descripcion: "Sesión de la app \(origen)")]
                                        : series)])
        s.origen = origen
        s.distanciaTotalM = dist > 0 ? dist : s.bloques.reduce(0) { $0 + $1.volumen }
        s.duracionEstimadaMin = duracion.flatMap { $0 > 0 ? $0 : nil }
        s.material = Array(Set(series.flatMap(\.material))).sorted()
        store.guardar(s)
        if comoPlantilla { store.guardarComoPlantilla(s) }
        dismiss()
        router.abrirSesiones(s.id, aviso: "Sesión creada")
    }
}

/// Sesiones reutilizables: se añaden a un día con un toque.
struct PlantillasView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @State private var elegida: Sesion?
    @State private var fecha = Date.now

    var body: some View {
        List {
            if store.plantillas.isEmpty {
                ContentUnavailableView("Aún no tienes plantillas", systemImage: "square.on.square",
                                       description: Text("Crea una desde cualquier sesión con «Guardar como plantilla» o al crear una sesión nueva."))
                    .listRowBackground(Color.clear)
            } else {
                Section {
                    ForEach(store.plantillas) { t in
                        Button {
                            fecha = .now
                            elegida = t
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(t.titulo).font(.headline).foregroundStyle(Color.primary)
                                    Text(resumenSesion(t)).font(.footnote).foregroundStyle(Color.secondary)
                                }
                                Spacer()
                                Image(systemName: "plus.circle.fill").font(.title3)
                            }
                        }
                    }
                    .onDelete { idx in idx.map { store.plantillas[$0].id }.forEach(store.borrarPlantilla) }
                } footer: {
                    Text("Toca una plantilla para añadirla a un día. Desliza para borrarla.")
                }
            }
        }
        .navigationTitle("Plantillas")
        .sheet(item: $elegida) { t in
            NavigationStack {
                Form {
                    Section {
                        Text(t.titulo).font(.headline)
                        DatePicker("Día", selection: $fecha, displayedComponents: .date).datePickerStyle(.graphical)
                    }
                }
                .navigationTitle("Añadir al calendario")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { elegida = nil } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Añadir") {
                            let dia = Plan.texto(fecha: fecha)
                            elegida = nil
                            if let s = store.usarPlantilla(t.id, fecha: dia) {
                                router.abrirSesiones(s.id, aviso: "Añadida el \(Plan.corto(dia))")
                            }
                        }
                    }
                }
            }
            .presentationDetents([.large])
        }
    }
}
