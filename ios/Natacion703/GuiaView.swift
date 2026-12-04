import SwiftUI

/// Cómo leer una sesión, escala RPE, sensaciones de cada zona y los ejercicios explicados.
struct GuiaView: View {
    @State private var busqueda = ""

    var body: some View {
        let g = Guia.shared
        let ejercicios = busqueda.isEmpty ? g.ejercicios : g.ejercicios.filter {
            $0.nombre.localizedStandardContains(busqueda) || $0.paraQue.localizedStandardContains(busqueda)
        }
        List {
            if busqueda.isEmpty {
                Section("Cómo leer una sesión") {
                    ForEach(g.glosario, id: \.self) { par in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(par.first ?? "").font(.headline)
                            Text(par.count > 1 ? par[1] : "").font(.callout).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }
                Section("Escala RPE (esfuerzo percibido)") {
                    ForEach(g.rpe, id: \.self) { f in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(f.first ?? "").font(.headline.monospacedDigit()).frame(width: 40, alignment: .leading)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(f.count > 1 ? f[1] : "").font(.subheadline.weight(.semibold))
                                Text(f.count > 2 ? f[2] : "").font(.callout).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Section("Qué se siente en cada zona") {
                    ForEach(g.zonas.keys.sorted(), id: \.self) { z in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Circle().fill(Color.zona(z)).frame(width: 10, height: 10)
                            Text(z).font(.headline).frame(width: 28, alignment: .leading)
                            Text(g.zonas[z] ?? "").font(.callout)
                        }
                    }
                }
            }
            Section("Ejercicios (\(ejercicios.count))") {
                ForEach(ejercicios) { e in
                    NavigationLink(value: Ruta.ejercicio(e.id)) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(e.nombre).font(.headline)
                            Text(e.paraQue).font(.footnote).foregroundStyle(.secondary).lineLimit(2)
                        }
                    }
                }
            }
        }
        .searchable(text: $busqueda, prompt: "Buscar ejercicio")
        .navigationTitle("Guía")
    }
}

struct EjercicioView: View {
    let id: String
    var body: some View {
        ScrollView {
            if let e = Guia.shared.ejercicio(id) {
                FichaEjercicio(ejercicio: e).padding()
            } else {
                ContentUnavailableView("Ejercicio no encontrado", systemImage: "questionmark.circle")
            }
        }
        .navigationTitle(Guia.shared.ejercicio(id)?.nombre ?? "Ejercicio")
        .navigationBarTitleDisplayMode(.inline)
    }
}
