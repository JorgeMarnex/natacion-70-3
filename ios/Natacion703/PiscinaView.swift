import SwiftUI

/// Modo piscina: una serie por pantalla con letra grande, temporizador de descanso y pantalla siempre encendida.
struct PiscinaView: View {
    let sesion: Sesion

    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var indice = 0
    @State private var restante: Int?
    @State private var temporizador: Task<Void, Never>?
    @State private var verComo = false

    private struct Paso { let bloque: Bloque; let serie: Serie; let clave: String }

    private var pasos: [Paso] {
        sesion.bloques.enumerated().flatMap { bi, b in
            b.series.enumerated().map { si, x in Paso(bloque: b, serie: x, clave: "\(bi).\(si)") }
        }
    }

    var body: some View {
        let pasos = self.pasos
        let i = min(indice, max(pasos.count - 1, 0))
        VStack(spacing: 0) {
            cabecera(i: i, total: pasos.count)
            if pasos.isEmpty {
                Spacer()
                Text("Esta sesión no tiene series").font(.title2)
                Spacer()
            } else {
                ScrollView { cuerpo(pasos[i], siguiente: i + 1 < pasos.count ? pasos[i + 1] : nil) }
                    .scrollBounceBehavior(.basedOnSize)
                    .gesture(DragGesture(minimumDistance: 40).onEnded { g in
                        if abs(g.translation.width) > 60, abs(g.translation.width) > abs(g.translation.height) {
                            mover(g.translation.width < 0 ? 1 : -1)
                        }
                    })
                navegacion(pasos[i], i: i, total: pasos.count)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .foregroundStyle(.white)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            temporizador?.cancel()
        }
        .sheet(isPresented: $verComo) {
            if pasos.indices.contains(i) {
                NavigationStack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("\(pasos[i].bloque.nombre) · \(pasos[i].serie.volumenTexto)").font(.headline).foregroundStyle(.secondary)
                            if !pasos[i].serie.descripcion.isEmpty { Text(pasos[i].serie.descripcion).font(.title3.bold()) }
                            ComoSeHace(serie: pasos[i].serie, bloque: pasos[i].bloque, enlaces: false)
                        }
                        .padding()
                    }
                    .navigationTitle("Cómo se hace")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Volver a la serie") { verComo = false } } }
                }
                .preferredColorScheme(.dark)
            }
        }
    }

    private func cabecera(i: Int, total: Int) -> some View {
        VStack(spacing: 10) {
            HStack {
                Text("\(i + 1) / \(total)").font(.headline.monospacedDigit())
                Spacer()
                Text(sesion.titulo).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.title2.bold()).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Salir del modo piscina")
            }
            GeometryReader { g in
                Capsule().fill(Color.white.opacity(0.15))
                    .overlay(alignment: .leading) {
                        Capsule().fill(Color.accentColor).frame(width: g.size.width * CGFloat(i + 1) / CGFloat(max(total, 1)))
                    }
            }
            .frame(height: 6)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }

    @ViewBuilder
    private func cuerpo(_ p: Paso, siguiente: Paso?) -> some View {
        let x = p.serie
        let ritmo = Plan.ritmo(x, zonas: store.zonas(en: sesion.fecha))
        let objetivo = Plan.objetivoPorRep(x, ritmo)
        let guia = Guia.shared
        VStack(alignment: .leading, spacing: 18) {
            Text([p.bloque.nombre, x.zona].filter { !$0.isEmpty }.joined(separator: " · ").uppercased())
                .font(.title3.weight(.semibold)).foregroundStyle(Color.zona(primeraZona(x.zona)))
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(x.reps > 1 ? "\(x.reps)×\(x.distanciaM)" : "\(x.distanciaM)")
                    .font(.system(size: 92, weight: .heavy).monospacedDigit())
                    .minimumScaleFactor(0.5).lineLimit(1)
                Text("m").font(.system(size: 36, weight: .bold)).foregroundStyle(.secondary)
            }
            if !x.descripcion.isEmpty {
                Text(x.descripcion).font(.system(size: 28, weight: .semibold))
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 12) {
                if let ritmo { Dato(titulo: "Ritmo /100", valor: ritmo.etiqueta) }
                if let objetivo, x.distanciaM >= 100 { Dato(titulo: "Cada \(x.distanciaM)", valor: objetivo) }
                Dato(titulo: "Descanso", valor: x.descansoS > 0 ? "\(x.descansoS)\"" : "—")
                if !x.material.isEmpty { Dato(titulo: "Material", valor: x.material.joined(separator: ", ")) }
                if let rpe = x.rpe { Dato(titulo: "RPE", valor: rpe) }
                if !x.zona.isEmpty, ritmo == nil { Dato(titulo: "Zona", valor: x.zona) }
            }
            if let clave = guia.claveRapida(x, bloque: p.bloque) {
                Text("💡 \(clave)").font(.system(size: 24, weight: .medium)).foregroundStyle(.yellow)
            }
            if Set(Plan.seriesCronometradas(sesion).map(\.clave)).contains(p.clave) {
                Label("Mira el reloj al terminar cada repetición", systemImage: "stopwatch")
                    .font(.title3).foregroundStyle(Color.accentColor)
            }
            if guia.tieneExplicacion(x, bloque: p.bloque) {
                Button { verComo = true } label: {
                    Label("Cómo se hace", systemImage: "book").font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
                .tint(.white)
            }
            if let restante {
                Text(restante > 0 ? "\(restante)" : "¡Sal!")
                    .font(.system(size: 120, weight: .heavy).monospacedDigit())
                    .foregroundStyle(restante > 0 ? Color.white : Color.green)
                    .frame(maxWidth: .infinity)
                    .contentTransition(.numericText(countsDown: true))
            }
            Group {
                if let siguiente {
                    Text("Después: \(siguiente.bloque.nombre) · \(siguiente.serie.corto) m")
                } else {
                    Text("Última serie 💪")
                }
            }
            .font(.title3).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
    }

    private func navegacion(_ p: Paso, i: Int, total: Int) -> some View {
        HStack(spacing: 12) {
            Button { mover(-1) } label: {
                Image(systemName: "chevron.left").font(.title.bold()).frame(width: 64, height: 64)
            }
            .buttonStyle(.bordered).tint(.white)
            .disabled(i == 0)
            .accessibilityLabel("Serie anterior")

            if p.serie.descansoS > 0 {
                Button { descansar(p.serie.descansoS) } label: {
                    Label("\(p.serie.descansoS)\"", systemImage: "timer").font(.title2.bold()).frame(maxWidth: .infinity, minHeight: 64)
                }
                .buttonStyle(.bordered).tint(.white)
            } else {
                Spacer()
            }

            if i == total - 1 {
                Button { router.registrarAlSalirDePiscina(sesion.id) } label: {
                    HStack { Text("Registrar"); Image(systemName: "chevron.right") }
                        .font(.title2.bold()).frame(maxWidth: .infinity, minHeight: 64)
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button { mover(1) } label: {
                    HStack { Text("Siguiente"); Image(systemName: "chevron.right") }
                        .font(.title2.bold()).frame(maxWidth: .infinity, minHeight: 64)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
    }

    private func mover(_ d: Int) {
        temporizador?.cancel()
        restante = nil
        withAnimation(.easeInOut(duration: 0.15)) {
            indice = max(0, min(pasos.count - 1, indice + d))
        }
    }

    private func descansar(_ segundos: Int) {
        temporizador?.cancel()
        restante = segundos
        temporizador = Task { @MainActor in
            var quedan = segundos
            while quedan > 0 {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
                quedan -= 1
                withAnimation { restante = quedan }
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            try? await Task.sleep(for: .seconds(2.5))
            if !Task.isCancelled { restante = nil }
        }
    }
}

private struct Dato: View {
    let titulo: String
    let valor: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo.uppercased()).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Text(valor).font(.system(size: 26, weight: .bold).monospacedDigit()).minimumScaleFactor(0.6).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }
}
