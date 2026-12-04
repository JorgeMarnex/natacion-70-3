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

enum Pestaña: Hashable { case hoy, calendario, sesiones, progreso, ajustes }

@MainActor
@Observable
final class Router {
    var pestaña: Pestaña = .hoy
    var rutaHoy: [Ruta] = []
    var rutaCalendario: [Ruta] = []
    var rutaSesiones: [Ruta] = []
    var rutaProgreso: [Ruta] = []
    var rutaAjustes: [Ruta] = []
    /// Sesión abierta en modo piscina (pantalla completa).
    var piscina: String?
    var aviso: String?

    func abrirSesiones(_ id: String?, aviso: String? = nil) {
        self.aviso = aviso
        pestaña = .sesiones
        rutaSesiones = id.map { [.sesion($0)] } ?? []
    }

    /// Al acabar en el modo piscina: cierra la pantalla completa y abre el registro de la sesión.
    func registrarAlSalirDePiscina(_ id: String) {
        piscina = nil
        pestaña = .sesiones
        rutaSesiones = [.sesion(id), .registrar(id)]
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
            Tab("Calendario", systemImage: "calendar", value: .calendario) {
                NavigationStack(path: $router.rutaCalendario) { CalendarioView().destinos() }
            }
            Tab("Sesiones", systemImage: "list.bullet", value: .sesiones) {
                NavigationStack(path: $router.rutaSesiones) { SesionesView().destinos() }
            }
            Tab("Progreso", systemImage: "chart.xyaxis.line", value: .progreso) {
                NavigationStack(path: $router.rutaProgreso) { ProgresoView().destinos() }
            }
            Tab("Ajustes", systemImage: "gearshape", value: .ajustes) {
                NavigationStack(path: $router.rutaAjustes) { AjustesView().destinos() }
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
            case .registrar(let id): RegistrarView(id: id)
            case .ejercicio(let id): EjercicioView(id: id)
            case .guia: GuiaView()
            case .plantillas: PlantillasView()
            }
        }
    }
}
