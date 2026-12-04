import SwiftUI

@main
struct Natacion703App: App {
    @State private var store = Store()
    @State private var watch = WatchService()
    @State private var router = Router()

    var body: some Scene {
        WindowGroup {
            RaizView()
                .environment(store)
                .environment(watch)
                .environment(router)
                .preferredColorScheme(.dark)
                // natacion703://importar?z=… (botón «Enviar al reloj» de la web app)
                .onOpenURL { url in
                    do {
                        let nuevas = Store.usaPortapapeles(url)
                            ? try store.importar(texto: UIPasteboard.general.string ?? "")
                            : try store.importar(url: url)
                        router.abrirSesiones(nuevas.count == 1 ? nuevas[0].id : nil,
                                             aviso: nuevas.count == 1 ? nil : "\(nuevas.count) sesiones recibidas")
                    } catch {
                        router.aviso = error.localizedDescription
                    }
                }
        }
    }
}

enum Pestaña: Hashable { case hoy, sesiones, guia, ajustes }

@MainActor
@Observable
final class Router {
    var pestaña: Pestaña = .hoy
    var rutaHoy: [Ruta] = []
    var rutaSesiones: [Ruta] = []
    var rutaGuia: [Ruta] = []
    /// Sesión abierta en modo piscina (pantalla completa).
    var piscina: String?
    var aviso: String?

    func abrirSesiones(_ id: String?, aviso: String? = nil) {
        self.aviso = aviso
        pestaña = .sesiones
        rutaSesiones = id.map { [.sesion($0)] } ?? []
    }
}

struct RaizView: View {
    @Environment(Router.self) private var router
    @Environment(Store.self) private var store

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.pestaña) {
            Tab("Hoy", systemImage: "sun.max", value: .hoy) {
                NavigationStack(path: $router.rutaHoy) { HoyView().destinos() }
            }
            Tab("Sesiones", systemImage: "list.bullet", value: .sesiones) {
                NavigationStack(path: $router.rutaSesiones) { SesionesView().destinos() }
            }
            Tab("Guía", systemImage: "book", value: .guia) {
                NavigationStack(path: $router.rutaGuia) { GuiaView().destinos() }
            }
            Tab("Ajustes", systemImage: "gearshape", value: .ajustes) {
                NavigationStack { AjustesView().destinos() }
            }
        }
        .fullScreenCover(item: Binding(get: { router.piscina.map(IdSesion.init) }, set: { router.piscina = $0?.id })) { item in
            if let s = store.sesion(item.id) { PiscinaView(sesion: s) }
        }
        .alert(router.aviso ?? "", isPresented: Binding(get: { router.aviso != nil }, set: { if !$0 { router.aviso = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }
}

struct IdSesion: Identifiable { let id: String }

extension View {
    func destinos() -> some View {
        navigationDestination(for: Ruta.self) { ruta in
            switch ruta {
            case .sesion(let id): SesionView(id: id)
            case .ejercicio(let id): EjercicioView(id: id)
            }
        }
    }
}
