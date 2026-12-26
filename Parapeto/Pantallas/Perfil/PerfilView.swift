import SwiftUI
import Nucleo

/// P3 · Perfil: el nivel y de dónde sale. `enFlujo` es al terminar las preguntas: sin las
/// respuestas, que se acaban de dar, y con el bloqueo a mano.
struct PerfilView: View {
    let enFlujo: Bool

    @Environment(Sesion.self) private var sesion
    @State private var ayuda = false

    var body: some View {
        Group {
            if let catalogo = sesion.catalogo, let perfil = sesion.perfil {
                if enFlujo {
                    lista(catalogo: catalogo, perfil: perfil)
                        .pieFijo {
                            BotonPrincipal(T("perfil.ver-plan")) {
                                sesion.cerrarFlujo()
                            }
                            .accessibilityIdentifier("perfil.ver-plan")
                        }
                } else {
                    lista(catalogo: catalogo, perfil: perfil)
                }
            } else {
                ErrorCatalogoView()
            }
        }
        .navigationTitle(T("perfil.titulo"))
        .navigationBarTitleDisplayMode(enFlujo ? .large : .inline)
        .sheet(isPresented: $ayuda) { HojaAyuda() }
    }

    private func respuesta(_ pregunta: Pregunta) -> String {
        let elegidas = FlujoCuestionario.elegidas(pregunta, respuestas: sesion.estado.respuestas)
        let textos = elegidas.compactMap { pregunta.opcion($0) }.map { sesion.texto($0.texto) }
        return textos.isEmpty ? T("perfil.sin-respuesta") : textos.joined(separator: "\n")
    }

    private func lista(catalogo: Catalogo, perfil: Perfil) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(Nombres.nivel(perfil.riesgo))
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("perfil.nivel")
                    ForEach(perfil.causas, id: \.self) { causa in
                        Text(sesion.texto(catalogo.cuestionario.causas.frase(causa)))
                    }
                    if perfil.causas.isEmpty {
                        Text(T("perfil.sin-causas"))
                    }
                }
                .padding(.vertical, 4)
            }

            if perfil.sigilo {
                Section {
                    FilaAviso(T("aviso.ruptura"), simbolo: "eye")
                    Button(T("perfil.ver-ayuda")) {
                        ayuda = true
                    }
                    .accessibilityIdentifier("perfil.ayuda")
                }
            }

            // Con el aviso, primero caben la ayuda y el bloqueo.
            if enFlujo, !perfil.sigilo, let plan = sesion.plan {
                Section {
                    LabeledContent(T("perfil.tareas"), value: "\(plan.totalCuenta)")
                    if !plan.empieza.isEmpty {
                        LabeledContent(
                            T("perfil.primeras", plan.empieza.count),
                            value: Nombres.minutos(plan.empieza.reduce(0) { $0 + $1.medida.minutos })
                        )
                    }
                }
            }

            if enFlujo {
                if sesion.bloqueoDisponible {
                    Section {
                        InterruptorBloqueo()
                            .accessibilityIdentifier("perfil.bloqueo")
                    } footer: {
                        Text(T("bloqueo.nota"))
                    }
                }
            } else {
                respuestas(catalogo)
            }
        }
        .listStyle(.insetGrouped)
    }

    private func respuestas(_ catalogo: Catalogo) -> some View {
        let preguntas = FlujoCuestionario.preguntas(catalogo.cuestionario, respuestas: sesion.estado.respuestas)
        return Section {
            ForEach(preguntas) { pregunta in
                VStack(alignment: .leading, spacing: 2) {
                    Text(sesion.texto(pregunta.titulo))
                        .font(.footnote)
                        .foregroundStyle(Color.texto2)
                    Text(respuesta(pregunta))
                }
                .accessibilityElement(children: .combine)
            }
            Button(T("perfil.cambiar")) {
                sesion.empezarCuestionario()
            }
            .accessibilityIdentifier("perfil.cambiar")
        } header: {
            Text(T("perfil.respuestas"))
        }
        .headerProminence(.increased)
    }
}
