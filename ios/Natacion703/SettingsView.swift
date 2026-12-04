import SwiftUI

enum Ajustes {
    static let pausasKey = "pausasEntreBloques"
    static let pausaMaterialKey = "pausaCambioMaterial"
    static let horaKey = "horaPorDefectoMin"
    static let horaPorDefecto = 7 * 60
    static let webApp = URL(string: "https://jorgemarnex.github.io/natacion-70-3/")!
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(WatchService.self) private var watch
    @Environment(SessionStore.self) private var store
    @AppStorage(Ajustes.pausasKey) private var pausas = true
    @AppStorage(Ajustes.pausaMaterialKey) private var pausaMaterial = true
    @AppStorage(Ajustes.horaKey) private var horaMin = Ajustes.horaPorDefecto
    @State private var confirmarBorrado = false

    private var hora: Binding<Date> {
        Binding {
            Calendar.current.date(byAdding: .minute, value: horaMin, to: Calendar.current.startOfDay(for: .now)) ?? .now
        } set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            horaMin = (c.hour ?? 7) * 60 + (c.minute ?? 0)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Pausa para cambiar de material", isOn: $pausaMaterial)
                    Toggle("Pausa abierta entre bloques", isOn: $pausas)
                    DatePicker("Hora por defecto", selection: hora, displayedComponents: .hourAndMinute)
                } header: {
                    Text("Entrenos en el reloj")
                } footer: {
                    Text("Pausa de material: antes de cada serie que necesita otro material, el reloj se para y te dice qué ponerte o quitarte («Ponte aletas», «Quítate snorkel»). Sigue cuando toques la pantalla.\nPausa entre bloques: lo mismo al empezar cada bloque, aunque no cambie el material. Sin pausas, pasa directo a la siguiente serie.")
                }

                Section("Estado") {
                    LabeledContent("Programar entrenos", value: estadoPermiso)
                    LabeledContent("Programados en el reloj", value: "\(watch.programados.count) de \(watch.maximo)")
                    if watch.autorizacion == .notDetermined && watch.soportado {
                        Button("Dar permiso") { Task { _ = await watch.pedirPermiso(); await watch.refrescar() } }
                    }
                    if !watch.programados.isEmpty {
                        Button("Quitar todos los entrenos programados", role: .destructive) { confirmarBorrado = true }
                    }
                }

                Section("Cómo funciona") {
                    Text("1. En la web app, abre la sesión y pulsa «⌚ Enviar al reloj». Se abre esta app con la sesión.")
                    Text("2. Elige día y hora y pulsa «Programar en el Apple Watch».")
                    Text("3. En la piscina: en el reloj abre Entreno; verás la sesión programada. Tócala para empezar.")
                    Text("Los tiempos y la explicación de cada ejercicio siguen en la web app (modo piscina y registro).")
                        .foregroundStyle(.secondary)
                    Link("Abrir la web app", destination: Ajustes.webApp)
                }
                .font(.callout)

                Section {
                    LabeledContent("Sesiones guardadas", value: "\(store.sesiones.count)")
                    LabeledContent("Versión", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "–")
                }
            }
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Hecho") { dismiss() } } }
            .confirmationDialog("¿Quitar todos los entrenos programados en el reloj?", isPresented: $confirmarBorrado, titleVisibility: .visible) {
                Button("Quitar todos", role: .destructive) {
                    Task {
                        for p in watch.programados { await watch.quitar(planID: p.plan.id) }
                        store.sincronizar(planesEnReloj: [])
                    }
                }
            }
            .task { await watch.refrescar() }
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
