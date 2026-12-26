import SwiftUI
import Nucleo

/// P2 · Preguntas: cuatro pantallas (cinco si preocupa alguien cercano). Las respuestas se
/// guardan según se marcan: se puede salir y volver. Lo que se salta toma su valor por defecto.
struct CuestionarioView: View {
    @Environment(Sesion.self) private var sesion
    @State private var camino: [Int] = []
    @State private var colocado = false

    private static let grupos = [
        ["activos"], ["adversarios"], ["acceso"], ["consecuencia", "probabilidad"], ["esfuerzo", "contexto"]
    ]

    private func calcularPaginas(_ cuestionario: Cuestionario) -> [[Pregunta]] {
        let preguntas = FlujoCuestionario.preguntas(cuestionario, respuestas: sesion.estado.respuestas)
        return Self.grupos
            .map { grupo in preguntas.filter { grupo.contains($0.id) } }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        if let cuestionario = sesion.catalogo?.cuestionario {
            let paginas = calcularPaginas(cuestionario)
            NavigationStack(path: $camino) {
                pagina(0, de: paginas, cuestionario: cuestionario)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button(T("comun.cerrar"), systemImage: "xmark") {
                                sesion.cerrarFlujo()
                            }
                            .accessibilityIdentifier("cuestionario.cerrar")
                        }
                    }
                    .navigationDestination(for: Int.self) { indice in
                        pagina(indice, de: paginas, cuestionario: cuestionario)
                    }
            }
            .onAppear { retomar(paginas) }
        } else {
            ErrorCatalogoView()
        }
    }

    /// La primera vez, por la primera pantalla sin responder. Al cambiar respuestas, desde el principio.
    private func retomar(_ paginas: [[Pregunta]]) {
        guard !colocado else { return }
        colocado = true
        guard !sesion.respuestasCompletas else { return }
        let elegidas = sesion.estado.respuestas?.elegidas ?? [:]
        let primera = paginas.firstIndex { $0.contains { elegidas[$0.id] == nil } } ?? paginas.count - 1
        if primera > 0 { camino = Array(1...primera) }
    }

    @ViewBuilder
    private func pagina(_ indice: Int, de paginas: [[Pregunta]], cuestionario: Cuestionario) -> some View {
        if paginas.indices.contains(indice) {
            let preguntas = paginas[indice]
            let ultima = indice == paginas.count - 1
            let respondida = preguntas.contains {
                !FlujoCuestionario.elegidas($0, respuestas: sesion.estado.respuestas).isEmpty
            }
            List {
                ForEach(preguntas) { seccion($0) }
                if ultima { seccionUso(cuestionario) }
            }
            .listStyle(.insetGrouped)
            .navigationBarTitleDisplayMode(.inline)
            .pieFijo {
                BotonPrincipal(ultima ? T("cuestionario.crear") : (respondida ? T("comun.siguiente") : T("comun.saltar"))) {
                    preguntas.forEach { sesion.darPorVista($0) }
                    if ultima {
                        sesion.terminarCuestionario()
                    } else {
                        camino.append(indice + 1)
                    }
                }
                .accessibilityIdentifier("cuestionario.siguiente")
            }
        }
    }

    // MARK: Preguntas

    private func indicacion(_ pregunta: Pregunta) -> String? {
        guard pregunta.tipo == .multiple else { return nil }
        guard let maximo = pregunta.maximo else { return T("cuestionario.elige.varias") }
        return T("cuestionario.elige.hasta", maximo)
    }

    private func cabecera(_ titulo: String, _ indicacion: String?, id: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titulo)
                .font(.title2.bold())
                .foregroundStyle(Color.primary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("cuestionario.pregunta.\(id)")
            if let indicacion {
                Text(indicacion)
                    .font(.subheadline)
                    .foregroundStyle(Color.secondary)
            }
        }
        .textCase(nil)
        .padding(.bottom, 6)
        .listRowInsets(EdgeInsets(top: 12, leading: 4, bottom: 6, trailing: 4))
    }

    private func seccion(_ pregunta: Pregunta) -> some View {
        let respuestas = sesion.estado.respuestas
        let marcadas = FlujoCuestionario.elegidas(pregunta, respuestas: respuestas)
        // El esfuerzo tiene un valor razonable: se enseña ya marcado.
        let elegidas = marcadas.isEmpty && pregunta.id == Cuestionario.Id.esfuerzo ? pregunta.porDefecto : marcadas
        let lleno = FlujoCuestionario.maximoAlcanzado(pregunta, respuestas: respuestas)

        return Section {
            ForEach(pregunta.opciones) { opcion in
                let elegida = elegidas.contains(opcion.id)
                FilaOpcion(
                    texto: sesion.texto(opcion.texto),
                    elegida: elegida,
                    disponible: elegida || !lleno || opcion.excluyente
                ) {
                    sesion.alternar(opcion.id, en: pregunta)
                }
                .accessibilityIdentifier("cuestionario.opcion.\(opcion.id)")
            }
        } header: {
            cabecera(sesion.texto(pregunta.titulo), indicacion(pregunta), id: pregunta.id)
        }
    }

    private func seccionUso(_ cuestionario: Cuestionario) -> some View {
        let usadas = sesion.estado.respuestas?.usa ?? []
        return Section {
            ForEach(cuestionario.usa) { opcion in
                FilaOpcion(texto: sesion.texto(opcion.texto), elegida: usadas.contains(opcion.id)) {
                    sesion.alternarUso(opcion.id)
                }
                .accessibilityIdentifier("cuestionario.uso.\(opcion.id)")
            }
        } header: {
            cabecera(T("cuestionario.uso.titulo"), T("cuestionario.uso.texto"), id: "usa")
        }
    }
}

/// Una opción, con la marca de selección de las listas del sistema.
private struct FilaOpcion: View {
    let texto: String
    let elegida: Bool
    var disponible = true
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 12) {
                Text(texto)
                    .foregroundStyle(disponible ? Color.primary : Color.secondary)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "checkmark")
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.marca)
                    .opacity(elegida ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .disabled(!disponible)
        .accessibilityAddTraits(elegida ? .isSelected : [])
    }
}
