import SwiftUI
import Nucleo

/// P2 · Cuestionario: una pregunta por pantalla y, al final, «¿Qué usas?». Las respuestas
/// se guardan según se marcan: se puede salir y volver.
struct CuestionarioView: View {
    @Environment(Sesion.self) private var sesion
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var paso = 0
    @State private var colocado = false
    @State private var haciaAtras = false

    var body: some View {
        if let cuestionario = sesion.catalogo?.cuestionario {
            let preguntas = FlujoCuestionario.preguntas(cuestionario, respuestas: sesion.estado.respuestas)
            let actual = min(paso, preguntas.count)
            pantalla(cuestionario: cuestionario, preguntas: preguntas, paso: actual)
                .onAppear {
                    guard !colocado else { return }
                    colocado = true
                    if sesion.respuestasCompletas {
                        paso = 0
                    } else {
                        paso = FlujoCuestionario.primeraSinResponder(cuestionario, respuestas: sesion.estado.respuestas)
                            ?? preguntas.count
                    }
                }
        } else {
            ErrorCatalogoView()
        }
    }

    private func mover(a nuevo: Int) {
        haciaAtras = nuevo < paso
        withAnimation(Tema.Gesto.si(reducir, Tema.Gesto.aparecer)) {
            paso = nuevo
        }
    }

    private var transicion: AnyTransition {
        if reducir { return .opacity }
        return .asymmetric(
            insertion: .move(edge: haciaAtras ? .leading : .trailing).combined(with: .opacity),
            removal: .move(edge: haciaAtras ? .trailing : .leading).combined(with: .opacity)
        )
    }

    @ViewBuilder
    private func pantalla(cuestionario: Cuestionario, preguntas: [Pregunta], paso: Int) -> some View {
        let enUso = paso >= preguntas.count
        let pregunta: Pregunta? = enUso ? nil : preguntas[paso]
        let cumple = pregunta.map { FlujoCuestionario.cumpleMinimo($0, respuestas: sesion.estado.respuestas) } ?? true

        PantallaConPie {
            HStack {
                if paso == 0 {
                    BotonTexto(T("comun.cerrar"), simbolo: "xmark") {
                        sesion.cerrarFlujo()
                    }
                    .accessibilityIdentifier("cuestionario.cerrar")
                } else {
                    BotonTexto(T("comun.atras"), simbolo: "chevron.left") {
                        mover(a: paso - 1)
                    }
                    .accessibilityIdentifier("cuestionario.atras")
                }
                Spacer()
                BotonTexto(T("comun.saltar")) {
                    if let pregunta {
                        sesion.saltar(pregunta)
                        mover(a: paso + 1)
                    } else {
                        sesion.vaciarUso()
                        sesion.terminarCuestionario()
                    }
                }
                .accessibilityIdentifier("cuestionario.saltar")
            }
            .frame(minHeight: Tema.Forma.tactilMinimo)

            if let pregunta {
                HStack(spacing: Tema.Hueco.s) {
                    Hilada(total: preguntas.count, hechas: paso, porHilada: max(1, preguntas.count), alto: 10, actual: paso)
                    Text(T("plan.progreso", paso + 1, preguntas.count))
                        .font(Tema.Letra.dato)
                        .foregroundStyle(Tema.Tinte.tinta3)
                        .fixedSize()
                }
                .padding(.top, Tema.Hueco.xs)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(T("cuestionario.progreso.a11y", paso + 1, preguntas.count))

                cuerpoPregunta(pregunta)
                    .id(pregunta.id)
                    .transition(transicion)
            } else {
                cuerpoUso(cuestionario)
                    .id("usa")
                    .transition(transicion)
            }
        } pie: {
            BotonPrincipal(enUso ? T("cuestionario.ver-perfil") : T("comun.siguiente")) {
                if let pregunta {
                    sesion.darPorVista(pregunta)
                    mover(a: paso + 1)
                } else {
                    sesion.terminarCuestionario()
                }
            }
            .disabled(!cumple)
            .accessibilityIdentifier("cuestionario.siguiente")
            if !cumple {
                Text(T("cuestionario.minimo"))
                    .font(Tema.Letra.pie)
                    .foregroundStyle(Tema.Tinte.tinta3)
            }
        }
    }

    private func indicacion(_ pregunta: Pregunta) -> String {
        switch pregunta.tipo {
        case .unica:
            return T("cuestionario.elige.una")
        case .multiple:
            if let maximo = pregunta.maximo {
                return maximo == 4 ? T("cuestionario.elige.hasta-cuatro") : T("cuestionario.elige.hasta", maximo)
            }
            return T("cuestionario.elige.varias")
        }
    }

    @ViewBuilder
    private func cuerpoPregunta(_ pregunta: Pregunta) -> some View {
        let titulo = sesion.texto(pregunta.titulo)
        let elegidas = FlujoCuestionario.elegidas(pregunta, respuestas: sesion.estado.respuestas)
        let lleno = FlujoCuestionario.maximoAlcanzado(pregunta, respuestas: sesion.estado.respuestas)
        let tipoA11y = pregunta.tipo == .unica ? T("cuestionario.unica.a11y") : T("cuestionario.varias.a11y")
        let etiqueta: String = titulo + " " + tipoA11y

        VStack(alignment: .leading, spacing: 0) {
            Text(titulo)
                .font(titulo.count > 48 ? Tema.Letra.titulo : Tema.Letra.titular)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
                .padding(.top, Tema.Hueco.l)
                .accessibilityLabel(etiqueta)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("cuestionario.pregunta.\(pregunta.id)")
            Text(indicacion(pregunta))
                .font(Tema.Letra.nota)
                .foregroundStyle(Tema.Tinte.tinta2)
                .sinTruncar()
                .padding(.top, Tema.Hueco.xs)

            VStack(spacing: Tema.Hueco.junta) {
                ForEach(Array(pregunta.opciones.enumerated()), id: \.element.id) { indice, opcion in
                    let marcada = elegidas.contains(opcion.id)
                    OpcionCuestionario(
                        texto: sesion.texto(opcion.texto),
                        multiple: pregunta.tipo == .multiple,
                        seleccionada: marcada,
                        atenuada: lleno && !marcada && !opcion.excluyente,
                        volteada: indice % 2 == 1
                    ) {
                        sesion.alternar(opcion.id, en: pregunta)
                    }
                    .padding(.top, opcion.excluyente ? Tema.Hueco.junta : 0)
                    .accessibilityIdentifier("cuestionario.opcion.\(opcion.id)")
                }
            }
            .padding(.top, Tema.Hueco.margen)
        }
    }

    @ViewBuilder
    private func cuerpoUso(_ cuestionario: Cuestionario) -> some View {
        let usadas = sesion.estado.respuestas?.usa ?? []

        VStack(alignment: .leading, spacing: 0) {
            Text(T("cuestionario.uso.titulo"))
                .font(Tema.Letra.titular)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
                .padding(.top, Tema.Hueco.l)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("cuestionario.pregunta.usa")
            Text(T("cuestionario.uso.texto"))
                .font(Tema.Letra.nota)
                .foregroundStyle(Tema.Tinte.tinta2)
                .sinTruncar()
                .padding(.top, Tema.Hueco.xs)

            VStack(spacing: Tema.Hueco.junta) {
                ForEach(Array(cuestionario.usa.enumerated()), id: \.element.id) { indice, opcion in
                    OpcionCuestionario(
                        texto: sesion.texto(opcion.texto),
                        multiple: true,
                        seleccionada: usadas.contains(opcion.id),
                        volteada: indice % 2 == 1
                    ) {
                        sesion.alternarUso(opcion.id)
                    }
                    .accessibilityIdentifier("cuestionario.uso.\(opcion.id)")
                }
            }
            .padding(.top, Tema.Hueco.margen)
        }
    }
}
