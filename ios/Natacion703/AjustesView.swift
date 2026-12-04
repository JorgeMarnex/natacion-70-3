import SwiftUI
import UniformTypeIdentifiers

enum Ajustes {
    static let pausasKey = "pausasEntreBloques"
    static let pausaMaterialKey = "pausaCambioMaterial"
    static let horaKey = "horaPorDefectoMin"
    static let horaPorDefecto = 7 * 60
}

/// Tests CSS y zonas, fechas del plan, Apple Watch y copia de seguridad.
struct AjustesView: View {
    @Environment(Store.self) private var store
    @Environment(WatchService.self) private var watch
    @AppStorage(Ajustes.pausasKey) private var pausas = true
    @AppStorage(Ajustes.pausaMaterialKey) private var pausaMaterial = true
    @AppStorage(Ajustes.horaKey) private var horaMin = Ajustes.horaPorDefecto

    @State private var nuevoTest = false
    @State private var importando = false
    @State private var copia: Estado?
    @State private var mensaje: String?
    @State private var confirmarQuitarTodos = false

    var body: some View {
        List {
            Section {
                ForEach(store.estado.cssTests.sorted { $0.fecha > $1.fecha }) { t in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(Plan.largo(t.fecha)).font(.subheadline)
                            Text("400 en \(Plan.texto(t.t400)) · 200 en \(Plan.texto(t.t200))").font(.footnote).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(Plan.texto(t.css))/100").font(.headline.monospacedDigit())
                    }
                }
                .onDelete { idx in
                    let orden = store.estado.cssTests.sorted { $0.fecha > $1.fecha }
                    idx.map { orden[$0].id }.forEach(store.borrarTest)
                }
                Button("Nuevo test CSS") { nuevoTest = true }
            } header: {
                Text("Tests CSS")
            } footer: {
                Text("Repite el test cada 6-8 semanas, al final de una semana de descarga. CSS = (T400 − T200) / 2. Las zonas se recalculan solas.")
            }

            if let t = store.testActual {
                Section("Zonas actuales (CSS \(Plan.texto(t.css))/100)") { TablaZonas(zonas: Plan.zonas(css: t.css)) }
            }

            SeccionFechas()

            Section {
                Toggle("Pausa para cambiar de material", isOn: $pausaMaterial)
                Toggle("Pausa abierta entre bloques", isOn: $pausas)
                DatePicker("Hora por defecto", selection: hora, displayedComponents: .hourAndMinute)
                LabeledContent("Programar entrenos", value: estadoPermiso)
                LabeledContent("Programados en el reloj", value: "\(watch.programados.count) de \(watch.maximo)")
                if watch.autorizacion == .notDetermined && watch.soportado {
                    Button("Dar permiso") { Task { _ = await watch.pedirPermiso(); await watch.refrescar() } }
                }
                if !watch.programados.isEmpty {
                    Button("Quitar todos los entrenos programados", role: .destructive) { confirmarQuitarTodos = true }
                }
            } header: {
                Text("Apple Watch")
            } footer: {
                Text("Pausa de material: antes de cada serie que necesita otro material, el reloj se para y te dice qué ponerte o quitarte. Pausa entre bloques: lo mismo al empezar cada bloque. En las dos, sigue cuando tocas la pantalla.")
            }

            Section {
                Button {
                    UIPasteboard.general.string = Coach.instrucciones
                    mensaje = "Instrucciones copiadas: pégaselas al coach"
                } label: {
                    Label("Copiar instrucciones", systemImage: "doc.on.doc")
                }
                DisclosureGroup("Ver texto") {
                    Text(Coach.instrucciones)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                }
            } header: {
                Text("Formato para el coach")
            } footer: {
                Text("Copia este texto y pégaselo al coach (Claude) para que te dé cada sesión en el formato que importa la app, con la explicación de cada ejercicio.")
            }

            Section {
                Button("Importar copia de seguridad…") { importando = true }
                ShareLink(item: CopiaJSON(data: store.exportar()), preview: SharePreview("Copia de Natación 70.3")) {
                    Text("Exportar todo (JSON)")
                }
                LabeledContent("Sesiones", value: "\(store.estado.sessions.count)")
                LabeledContent("Plantillas", value: "\(store.plantillas.count)")
                LabeledContent("Versión", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "–")
            } header: {
                Text("Datos")
            } footer: {
                Text("Para pasar tus datos de la web: en la web, Ajustes → Exportar todo, guarda el fichero en Archivos y luego aquí «Importar copia de seguridad». Sustituye los datos de la app.")
            }
        }
        .navigationTitle("Ajustes")
        .task { await watch.refrescar() }
        .sheet(isPresented: $nuevoTest) { NuevoTestView() }
        .fileImporter(isPresented: $importando, allowedContentTypes: [.json, .plainText]) { resultado in
            do {
                let url = try resultado.get()
                let acceso = url.startAccessingSecurityScopedResource()
                defer { if acceso { url.stopAccessingSecurityScopedResource() } }
                copia = try store.leerCopia(try Data(contentsOf: url))
            } catch {
                mensaje = error.localizedDescription
            }
        }
        .confirmationDialog(textoCopia, isPresented: Binding(get: { copia != nil }, set: { if !$0 { copia = nil } }), titleVisibility: .visible) {
            Button("Sustituir mis datos", role: .destructive) {
                if let copia { store.restaurar(copia) }
                mensaje = "Datos importados"
            }
        } message: {
            Text("Se sustituyen las sesiones, registros, tests y fechas actuales de la app por los de la copia.")
        }
        .confirmationDialog("¿Quitar todos los entrenos programados en el reloj?", isPresented: $confirmarQuitarTodos, titleVisibility: .visible) {
            Button("Quitar todos", role: .destructive) {
                Task {
                    for p in watch.programados { await watch.quitar(planID: p.plan.id) }
                    store.sincronizar(planesEnReloj: [])
                }
            }
        }
        .alert(mensaje ?? "", isPresented: Binding(get: { mensaje != nil }, set: { if !$0 { mensaje = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }

    private var textoCopia: String {
        guard let c = copia else { return "" }
        let hechas = c.sessions.filter(\.hecha).count
        return "Copia con \(c.sessions.count) sesiones (\(hechas) registradas) y \(c.cssTests.count) tests CSS"
    }

    private var hora: Binding<Date> {
        Binding {
            Calendar.current.date(byAdding: .minute, value: horaMin, to: Calendar.current.startOfDay(for: .now)) ?? .now
        } set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            horaMin = (c.hour ?? 7) * 60 + (c.minute ?? 0)
        }
    }

    private var estadoPermiso: String {
        guard watch.soportado else { return "No disponible aquí" }
        switch watch.autorizacion {
        case .authorized: return "Permitido"
        case .denied: return "Denegado"
        case .restricted: return "Restringido"
        case .notDetermined: return "Sin pedir"
        @unknown default: return "–"
        }
    }
}

/// Fichero JSON para compartir la copia de seguridad.
struct CopiaJSON: Transferable {
    let data: Data
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }
            .suggestedFileName("natacion-70.3-\(Plan.hoy()).json")
    }
}

private struct SeccionFechas: View {
    @Environment(Store.self) private var store

    var body: some View {
        Section("Fechas del plan") {
            fecha("Inicio del plan (lunes)", \.planStart)
            fecha("Fin del plan base", \.baseEnd)
            fecha("Carrera", \.raceDate)
            TextField("Nombre de la carrera", text: Binding(get: { store.config.raceName }, set: { v in
                var c = store.config; c.raceName = v; store.actualizarConfig(c)
            }))
        }
    }

    private func fecha(_ titulo: String, _ campo: WritableKeyPath<Config, String>) -> some View {
        DatePicker(titulo, selection: Binding(get: { Plan.fecha(store.config[keyPath: campo]) ?? .now }, set: { d in
            var c = store.config
            c[keyPath: campo] = Plan.texto(fecha: d)
            store.actualizarConfig(c)
        }), displayedComponents: .date)
    }
}

struct NuevoTestView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var fecha = Date.now
    @State private var t400 = ""
    @State private var t200 = ""

    var body: some View {
        let a = Plan.segundos(t400), b = Plan.segundos(t200)
        let valido = a != nil && b != nil && a! > b!
        NavigationStack {
            Form {
                DatePicker("Fecha", selection: $fecha, displayedComponents: .date)
                TextField("400 m (p. ej. 8:00 o 800)", text: $t400).keyboardType(.decimalPad)
                TextField("200 m (p. ej. 3:45 o 345)", text: $t200).keyboardType(.decimalPad)
                if valido, let a, let b {
                    let css = (a - b) / 2
                    Section("Resultado") {
                        LabeledContent("CSS", value: "\(Plan.texto(css))/100")
                        TablaZonas(zonas: Plan.zonas(css: css))
                    }
                }
            }
            .navigationTitle("Nuevo test CSS")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        if let a, let b { store.añadirTest(TestCSS(fecha: Plan.texto(fecha: fecha), t400: a, t200: b)) }
                        dismiss()
                    }
                    .disabled(!valido)
                }
            }
        }
    }
}
