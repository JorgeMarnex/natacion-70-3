import SwiftUI

struct ContentView: View {
    @Environment(SessionStore.self) private var store
    @Environment(WatchService.self) private var watch
    @Environment(Router.self) private var router
    @State private var mostrarAjustes = false

    private var hoy: String { Sesion.isoFormatter.string(from: .now) }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.path) {
            Group {
                if store.sesiones.isEmpty {
                    vacio
                } else {
                    lista
                }
            }
            .navigationTitle("Natación 70.3")
            .navigationDestination(for: String.self) { id in
                if let g = store.sesion(id: id) {
                    SessionDetailView(guardada: g)
                } else {
                    ContentUnavailableView("Sesión no encontrada", systemImage: "questionmark.circle")
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { mostrarAjustes = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Ajustes")
                }
                ToolbarItem(placement: .topBarTrailing) { botonPegar }
            }
            .sheet(isPresented: $mostrarAjustes) { SettingsView() }
            .alert(router.aviso ?? "", isPresented: Binding(get: { router.aviso != nil }, set: { if !$0 { router.aviso = nil } })) {
                Button("OK", role: .cancel) {}
            }
            .task { await sincronizar() }
            .refreshable { await sincronizar() }
        }
    }

    private var botonPegar: some View {
        PasteButton(payloadType: String.self) { textos in
            Task { @MainActor in pegar(textos.first ?? "") }
        }
        .labelStyle(.iconOnly)
        .buttonBorderShape(.capsule)
    }

    private var lista: some View {
        let proximas = store.ordenadas.filter { ($0.sesion.fecha ?? hoy) >= hoy }.reversed()
        let pasadas = store.ordenadas.filter { ($0.sesion.fecha ?? hoy) < hoy }
        return List {
            if !proximas.isEmpty {
                Section("Próximas") { ForEach(Array(proximas)) { fila($0) } }
            }
            if !pasadas.isEmpty {
                Section("Anteriores") { ForEach(pasadas) { fila($0) } }
            }
            Section {
                Text("Para añadir una sesión: en la web, abre la sesión y pulsa «⌚ Enviar al reloj». También puedes copiar el JSON del coach y pulsar Pegar (arriba a la derecha).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func fila(_ g: SesionGuardada) -> some View {
        NavigationLink(value: g.id) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Formato.fechaLarga(g.sesion.fecha)).font(.caption).foregroundStyle(.secondary)
                Text(g.sesion.titulo).font(.headline)
                HStack(spacing: 8) {
                    Text("\(g.sesion.distancia) m")
                    if let min = g.sesion.duracionEstimadaMin { Text("· \(min) min") }
                    Spacer()
                    if watch.estaProgramado(g.planID), let f = g.programada {
                        Label(Formato.fechaHora(f), systemImage: "applewatch")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, 2)
        }
        .swipeActions {
            Button(role: .destructive) {
                Task {
                    await watch.quitar(planID: g.planID)
                    store.borrar(g.id)
                }
            } label: { Label("Borrar", systemImage: "trash") }
        }
    }

    private var vacio: some View {
        ContentUnavailableView {
            Label("Sin sesiones", systemImage: "figure.pool.swim")
        } description: {
            Text("En la web app, abre una sesión y pulsa «⌚ Enviar al reloj».\n\nO copia el JSON que te da el coach y pégalo aquí.")
        } actions: {
            PasteButton(payloadType: String.self) { textos in
                Task { @MainActor in pegar(textos.first ?? "") }
            }
        }
    }

    private func pegar(_ texto: String) {
        do {
            let nuevas = try store.importar(texto: texto)
            router.abrir(nuevas.count == 1 ? nuevas[0].id : nil, aviso: nuevas.count == 1 ? nil : "\(nuevas.count) sesiones importadas")
        } catch {
            router.aviso = error.localizedDescription
        }
    }

    private func sincronizar() async {
        await watch.refrescar()
        if watch.autorizacion == .authorized {
            store.sincronizar(planesEnReloj: Set(watch.programados.map(\.plan.id)))
        }
    }
}

enum Formato {
    static func fechaLarga(_ iso: String?) -> String {
        guard let iso, let d = Sesion.isoFormatter.date(from: iso) else { return "Sin fecha" }
        return d.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "es_ES"))).capitalizedFirst
    }

    static func fechaHora(_ d: Date) -> String {
        d.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(Locale(identifier: "es_ES")))
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
