import SwiftUI
import WorkoutKit

struct SessionDetailView: View {
    let guardada: SesionGuardada

    @Environment(SessionStore.self) private var store
    @Environment(WatchService.self) private var watch
    @AppStorage(Ajustes.pausasKey) private var pausas = true
    @AppStorage(Ajustes.pausaMaterialKey) private var pausaMaterial = true
    @AppStorage(Ajustes.horaKey) private var horaPorDefecto = Ajustes.horaPorDefecto

    @State private var fecha = Date.now
    @State private var enviando = false
    @State private var mensaje: String?
    @State private var error: String?
    @State private var mostrarPreview = false

    private var sesion: Sesion { store.sesion(id: guardada.id)?.sesion ?? guardada.sesion }
    private var actual: SesionGuardada { store.sesion(id: guardada.id) ?? guardada }
    private var planReloj: PlanReloj { WorkoutBuilder.construir(sesion, pausasEntreBloques: pausas, pausasMaterial: pausaMaterial) }
    private var programado: Bool { watch.estaProgramado(actual.planID) }

    var body: some View {
        let plan = planReloj
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(Formato.fechaLarga(sesion.fecha)).font(.subheadline).foregroundStyle(.secondary)
                    Text(sesion.titulo).font(.title2.bold())
                    Text(resumen).foregroundStyle(.secondary)
                    if !sesion.material.isEmpty {
                        Text("Material: " + sesion.material.joined(separator: ", ")).font(.subheadline)
                    }
                }
                .padding(.vertical, 4)
                if let notas = sesion.notasCoach, !notas.isEmpty {
                    Text(notas).font(.callout)
                }
            }

            Section {
                if programado, let f = actual.programada {
                    Label("Programado para el \(Formato.fechaHora(f))", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
                DatePicker("Día y hora", selection: $fecha, in: Calendar.current.startOfDay(for: .now)...)
                Button {
                    Task { await programar(plan) }
                } label: {
                    HStack {
                        Spacer()
                        if enviando { ProgressView() } else {
                            HStack(spacing: 8) {
                                Image(systemName: "applewatch.watchface")
                                Text(programado ? "Volver a programar" : "Programar en el Apple Watch")
                            }
                            .font(.headline)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .disabled(enviando)

                if programado {
                    Button("Quitar del reloj", role: .destructive) {
                        Task {
                            await watch.quitar(planID: actual.planID)
                            store.marcarProgramada(actual.id, fecha: nil)
                            mensaje = "Quitado del reloj"
                        }
                    }
                }
                Button {
                    mostrarPreview = true
                } label: {
                    Label("Guardar en mis entrenos del reloj", systemImage: "square.and.arrow.down")
                }
            } header: {
                Text("Apple Watch")
            } footer: {
                Text("«Programar» lo pone en la app Entreno del reloj para ese día, listo para empezar. «Guardar» lo añade a tus entrenos personalizados para usarlo cuando quieras. En el reloj: Entreno → Natación en piscina → entrenos personalizados.")
            }

            Section {
                ForEach(plan.pasos) { paso in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: icono(paso.tipo))
                            .foregroundStyle(color(paso.tipo))
                            .frame(width: 22)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(paso.titulo).font(.body.weight(.semibold))
                            if !paso.detalle.isEmpty {
                                Text(paso.detalle).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("Así se verá en el reloj")
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(plan.avisos, id: \.self) { Text($0) }
                    Text("Las series se pasan solas al completar la distancia y el descanso se cuenta solo. \(pausas || pausaMaterial ? "En las pausas (también en las de material) el reloj espera a que toques la pantalla para seguir." : "")")
                }
            }
        }
        .navigationTitle("Sesión")
        .navigationBarTitleDisplayMode(.inline)
        .workoutPreview(plan.plan(id: actual.planID), isPresented: $mostrarPreview)
        .onAppear { fecha = actual.programada ?? fechaPorDefecto }
        .alert("No se pudo enviar", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(error ?? "") }
        .alert(mensaje ?? "", isPresented: Binding(get: { mensaje != nil }, set: { if !$0 { mensaje = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }

    private var resumen: String {
        var p = ["\(sesion.distancia) m"]
        if let m = sesion.duracionEstimadaMin { p.append("\(m) min") }
        if let t = sesion.tipoSesion { p.append(t.replacingOccurrences(of: "_", with: " ").capitalizedFirst) }
        return p.joined(separator: " · ")
    }

    private var fechaPorDefecto: Date {
        let base = sesion.fechaDate ?? .now
        let dia = max(Calendar.current.startOfDay(for: base), Calendar.current.startOfDay(for: .now))
        return Calendar.current.date(byAdding: .minute, value: horaPorDefecto, to: dia) ?? base
    }

    private func programar(_ plan: PlanReloj) async {
        enviando = true
        defer { enviando = false }
        do {
            try await watch.programar(plan.plan(id: actual.planID), en: fecha)
            store.marcarProgramada(actual.id, fecha: fecha)
            mensaje = "Listo: aparecerá en la app Entreno del reloj el \(Formato.fechaHora(fecha))."
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func icono(_ t: PasoVista.Tipo) -> String {
        switch t {
        case .calentamiento: "flame"
        case .serie: "figure.pool.swim"
        case .pausa: "hand.tap"
        case .material: "arrow.triangle.2.circlepath"
        case .enfriamiento: "wind"
        }
    }

    private func color(_ t: PasoVista.Tipo) -> Color {
        switch t {
        case .calentamiento: .orange
        case .serie: .accentColor
        case .pausa: .secondary
        case .material: .yellow
        case .enfriamiento: .teal
        }
    }
}
