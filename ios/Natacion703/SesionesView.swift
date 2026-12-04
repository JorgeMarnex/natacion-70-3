import SwiftUI

/// Lista de sesiones (pendientes / hechas) e importación de la sesión del coach.
struct SesionesView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @State private var filtro = 0
    @State private var error: String?
    @State private var nueva = false

    var body: some View {
        let hoy = Plan.hoy()
        let todas = store.sesiones
        let hechas = Array(todas.filter(\.hecha).reversed())
        let pendientes = todas.filter { !$0.hecha && ($0.fecha ?? "9999") >= Plan.sumar(hoy, dias: -14) }
        let lista = filtro == 0 ? pendientes : hechas

        List {
            Section {
                Picker("Mostrar", selection: $filtro) {
                    Text("Pendientes").tag(0)
                    Text("Hechas (\(hechas.count))").tag(1)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section {
                if lista.isEmpty {
                    Text(filtro == 0 ? "No hay sesiones pendientes. Copia la próxima sesión del coach (el JSON) y pulsa Pegar, o crea una con +." : "Aún no has registrado ninguna sesión.")
                        .foregroundStyle(.secondary)
                }
                ForEach(lista) { s in
                    NavigationLink(value: Ruta.sesion(s.id)) { FilaSesion(sesion: s, hoy: hoy) }
                }
                .onDelete { idx in
                    let ids = idx.map { lista[$0].id }
                    Task {
                        for id in ids {
                            await watchQuitar(id)
                            store.borrar(id)
                        }
                    }
                }
            }
        }
        .navigationTitle("Sesiones")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink(value: Ruta.guia) { Label("Guía de ejercicios", systemImage: "book") }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Nueva sesión o Stamina", systemImage: "square.and.pencil") { nueva = true }
                    Button("Plantillas (\(store.plantillas.count))", systemImage: "square.on.square") {
                        router.rutaSesiones.append(.plantillas)
                    }
                } label: {
                    Label("Añadir", systemImage: "plus")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                PasteButton(payloadType: String.self) { textos in
                    Task { @MainActor in importar(textos.joined(separator: "\n")) }
                }
                .labelStyle(.iconOnly)
            }
        }
        .sheet(isPresented: $nueva) { NuevaSesionView() }
        .alert("No se pudo importar", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(error ?? "") }
    }

    @Environment(WatchService.self) private var watch

    private func watchQuitar(_ id: String) async {
        await watch.quitar(planID: store.enReloj(id).planID)
    }

    private func importar(_ texto: String) {
        do {
            let nuevas = try store.importar(texto: texto)
            router.abrirSesiones(nuevas.count == 1 ? nuevas[0].id : nil,
                                 aviso: nuevas.count == 1 ? nil : "\(nuevas.count) sesiones importadas")
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct FilaSesion: View {
    let sesion: Sesion
    let hoy: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(Plan.largo(sesion.fecha)).font(.footnote).foregroundStyle(.secondary)
                Text(sesion.titulo).font(.headline)
                Text(resumenSesion(sesion)).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            if sesion.hecha {
                VStack(alignment: .trailing, spacing: 4) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    if let r = Plan.ritmoPrincipal(sesion) { Text("\(Plan.texto(r))/100").font(.footnote.monospacedDigit()) }
                }
            } else if let f = sesion.fecha, f < hoy {
                Chip(texto: "Sin registrar", color: .orange)
            }
        }
        .padding(.vertical, 2)
    }
}
