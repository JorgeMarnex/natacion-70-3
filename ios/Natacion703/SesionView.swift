import SwiftUI
import WorkoutKit

/// Detalle de una sesión: bloques y series con su explicación, modo piscina, Apple Watch y acciones.
struct SesionView: View {
    let id: String

    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var confirmarBorrado = false
    @State private var otraFecha = Date.now
    @State private var mensaje: String?
    @State private var editando = false
    @State private var registrando = false

    var body: some View {
        if let s = store.sesion(id) {
            contenido(s)
        } else {
            ContentUnavailableView("Sesión no encontrada", systemImage: "questionmark.circle")
        }
    }

    @ViewBuilder
    private func contenido(_ s: Sesion) -> some View {
        let zonas = store.zonas(en: s.fecha)
        let cronometradas = Set(Plan.seriesCronometradas(s).map(\.clave))
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(Plan.largo(s.fecha)).font(.subheadline).foregroundStyle(.secondary)
                    Text(s.titulo).font(.title2.bold())
                    Text(resumenSesion(s)).foregroundStyle(.secondary)
                    if !s.material.isEmpty { ChipsMaterial(material: s.material).padding(.top, 2) }
                }
                .padding(.vertical, 4)
                HStack(spacing: 10) {
                    Button {
                        router.piscina = s.id
                    } label: {
                        Label("Modo piscina", systemImage: "figure.pool.swim")
                            .font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    // Botón (no NavigationLink): dentro de una fila de List el enlace ocupa toda la fila.
                    Button {
                        registrando = true
                    } label: {
                        Text(s.hecha ? "Editar registro" : "Registrar")
                            .font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.bordered)
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            } footer: {
                Text("Toca «Cómo se hace» en cada serie para ver la explicación paso a paso. Los términos están en Guía → Cómo leer una sesión.")
            }

            if s.hecha {
                Section {
                    Text(Plan.resumenParaCoach(s, zonas: zonas)).font(.callout)
                    Button {
                        UIPasteboard.general.string = Plan.resumenParaCoach(s, zonas: zonas)
                        mensaje = "Resumen copiado: pégaselo al coach"
                    } label: {
                        Label("Copiar resumen para el coach", systemImage: "doc.on.doc")
                    }
                } header: {
                    Label("Hecha", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                }
            }

            if !s.notasCoach.isEmpty {
                Section("Notas del coach") { Text(s.notasCoach) }
            }

            ForEach(Array(s.bloques.enumerated()), id: \.offset) { bi, b in
                Section {
                    if !b.objetivo.isEmpty {
                        Text("🎯 \(b.objetivo)").font(.callout).foregroundStyle(.secondary)
                    }
                    ForEach(Array(b.series.enumerated()), id: \.offset) { si, x in
                        SerieFila(serie: x, bloque: b, zonas: zonas, cronometrada: cronometradas.contains("\(bi).\(si)"))
                    }
                } header: {
                    Text("\(bi + 1). \(b.nombre) · \(b.volumen) m")
                }
            }

            SeccionReloj(sesion: s)

            Section("Más acciones") {
                Button("Editar sesión") { editando = true }
                Button("Guardar como plantilla") {
                    store.guardarComoPlantilla(s)
                    mensaje = "Guardada en Sesiones → + → Plantillas"
                }
                DatePicker("Otra fecha", selection: $otraFecha, displayedComponents: .date)
                Button("Mover a esa fecha") {
                    store.mover(s.id, a: Plan.texto(fecha: otraFecha))
                    mensaje = "Movida al \(Plan.largo(Plan.texto(fecha: otraFecha)).lowercased())"
                }
                Button("Duplicar en esa fecha") {
                    if let copia = store.duplicar(s.id, a: Plan.texto(fecha: otraFecha)) {
                        router.abrirSesiones(copia.id, aviso: "Sesión duplicada")
                    }
                }
                Button("Copiar JSON") {
                    let enc = JSONEncoder()
                    enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
                    UIPasteboard.general.string = (try? enc.encode(s)).flatMap { String(data: $0, encoding: .utf8) }
                    mensaje = "JSON copiado"
                }
                Button("Borrar sesión", role: .destructive) { confirmarBorrado = true }
            }
        }
        .navigationTitle("Sesión")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { Button("Editar") { editando = true } }
        }
        .sheet(isPresented: $editando) { EditarSesionView(sesion: s) }
        .navigationDestination(isPresented: $registrando) { RegistrarView(id: s.id) }
        .onAppear { otraFecha = s.fechaDate ?? .now }
        .confirmationDialog("¿Borrar «\(s.titulo)»?", isPresented: $confirmarBorrado, titleVisibility: .visible) {
            Button("Borrar", role: .destructive) {
                store.borrar(s.id)
                dismiss()
            }
        } message: { Text("Se borra también su registro. No se puede deshacer.") }
        .alert(mensaje ?? "", isPresented: Binding(get: { mensaje != nil }, set: { if !$0 { mensaje = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }
}

/// Programar la sesión en el Apple Watch y ver cómo quedará.
struct SeccionReloj: View {
    let sesion: Sesion

    @Environment(Store.self) private var store
    @Environment(WatchService.self) private var watch
    @AppStorage(Ajustes.pausasKey) private var pausas = true
    @AppStorage(Ajustes.pausaMaterialKey) private var pausaMaterial = true
    @AppStorage(Ajustes.horaKey) private var horaPorDefecto = Ajustes.horaPorDefecto

    @State private var fecha = Date.now
    @State private var enviando = false
    @State private var mensaje: String?
    @State private var error: String?
    @State private var mostrarPreview = false
    @State private var verPasos = false

    var body: some View {
        let reloj = store.enReloj(sesion.id)
        let plan = WorkoutBuilder.construir(Plan.conRitmos(sesion, zonas: store.zonas(en: sesion.fecha)),
                                            pausasEntreBloques: pausas, pausasMaterial: pausaMaterial)
        let programado = watch.estaProgramado(reloj.planID)
        Section {
            if programado, let f = reloj.programada {
                Label("Programado para el \(Plan.conHora(f))", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
            DatePicker("Día y hora", selection: $fecha, in: Calendar.current.startOfDay(for: .now)...)
            Button {
                Task { await programar(plan, id: reloj.planID) }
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
                        await watch.quitar(planID: reloj.planID)
                        store.marcarProgramada(sesion.id, fecha: nil)
                        mensaje = "Quitado del reloj"
                    }
                }
            }
            Button {
                mostrarPreview = true
            } label: {
                Label("Guardar en mis entrenos del reloj", systemImage: "square.and.arrow.down")
            }
            DisclosureGroup("Así se verá en el reloj (\(plan.pasos.count) pasos)", isExpanded: $verPasos) {
                ForEach(plan.pasos) { paso in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: icono(paso.tipo)).foregroundStyle(color(paso.tipo)).frame(width: 22)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(paso.titulo).font(.body.weight(.semibold))
                            if !paso.detalle.isEmpty { Text(paso.detalle).font(.subheadline).foregroundStyle(.secondary) }
                        }
                    }
                    .padding(.vertical, 2)
                }
                ForEach(plan.avisos, id: \.self) { Text($0).font(.footnote).foregroundStyle(.secondary) }
            }
        } header: {
            Text("Apple Watch")
        } footer: {
            Text("«Programar» lo pone en la app Entreno del reloj para ese día. «Guardar» lo añade a tus entrenos personalizados (Entreno → Natación en piscina). Las series se pasan solas al completar la distancia; en las pausas de material el reloj espera a que toques la pantalla.")
        }
        .workoutPreview(plan.plan(id: reloj.planID), isPresented: $mostrarPreview)
        .onAppear { fecha = reloj.programada ?? fechaPorDefecto }
        .task { await watch.refrescar() }
        .alert("No se pudo enviar", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(error ?? "") }
        .alert(mensaje ?? "", isPresented: Binding(get: { mensaje != nil }, set: { if !$0 { mensaje = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }

    private var fechaPorDefecto: Date {
        let base = sesion.fechaDate ?? .now
        let dia = max(Calendar.current.startOfDay(for: base), Calendar.current.startOfDay(for: .now))
        return Calendar.current.date(byAdding: .minute, value: horaPorDefecto, to: dia) ?? base
    }

    private func programar(_ plan: PlanReloj, id: UUID) async {
        enviando = true
        defer { enviando = false }
        do {
            try await watch.programar(plan.plan(id: id), en: fecha)
            store.marcarProgramada(sesion.id, fecha: fecha)
            mensaje = "Listo: aparecerá en la app Entreno del reloj el \(Plan.conHora(fecha))."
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
