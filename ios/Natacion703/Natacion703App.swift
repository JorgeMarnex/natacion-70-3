import SwiftUI

@main
struct Natacion703App: App {
    @State private var store = SessionStore()
    @State private var watch = WatchService()
    @State private var router = Router()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .environment(watch)
                .environment(router)
                .preferredColorScheme(.dark)
                // natacion703://importar?d=… (botón «Enviar al reloj» de la web app)
                .onOpenURL { url in
                    do {
                        let nuevas = SessionStore.usaPortapapeles(url)
                            ? try store.importar(texto: UIPasteboard.general.string ?? "")
                            : try store.importar(url: url)
                        router.abrir(nuevas.count == 1 ? nuevas[0].id : nil, aviso: nuevas.count == 1 ? nil : "\(nuevas.count) sesiones recibidas")
                    } catch {
                        router.aviso = error.localizedDescription
                    }
                }
        }
    }
}

@MainActor
@Observable
final class Router {
    var path: [String] = []
    var aviso: String?

    func abrir(_ id: String?, aviso: String? = nil) {
        self.aviso = aviso
        path = id.map { [$0] } ?? []
    }
}
