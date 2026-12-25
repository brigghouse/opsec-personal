import SwiftUI
import Nucleo

/// P3 · Perfil: el nivel con su explicación, el esfuerzo aceptado y las respuestas.
/// `enFlujo` es la primera vez, al terminar el cuestionario: lleva «Ver mi plan».
struct PerfilView: View {
    let enFlujo: Bool

    @Environment(Sesion.self) private var sesion
    @State private var ayuda = false
    @State private var ofertaDescartada = false

    var body: some View {
        Group {
            if let catalogo = sesion.catalogo, let perfil = sesion.perfil {
                if enFlujo {
                    PantallaConPie {
                        contenido(catalogo: catalogo, perfil: perfil)
                    } pie: {
                        BotonPrincipal(T("perfil.ver-plan")) {
                            sesion.cerrarFlujo()
                        }
                        .accessibilityIdentifier("perfil.ver-plan")
                    }
                } else {
                    ScrollView {
                        contenido(catalogo: catalogo, perfil: perfil)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, Tema.Hueco.margen)
                            .padding(.bottom, Tema.Hueco.l)
                    }
                    .background(Tema.Tinte.suelo)
                }
            } else {
                ErrorCatalogoView()
            }
        }
        .navigationTitle(T("perfil.titulo"))
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $ayuda) {
            NavigationStack {
                AyudaView(comoHoja: true)
            }
        }
    }

    private var nombreBiometria: String {
        switch sesion.biometria {
        case .faceID: return T("bloqueo.oferta.faceid")
        case .touchID: return T("bloqueo.oferta.touchid")
        case .ninguna: return T("bloqueo.oferta.codigo")
        }
    }

    private func esfuerzo(_ catalogo: Catalogo, perfil: Perfil) -> String {
        let pregunta = catalogo.cuestionario.pregunta(Cuestionario.Id.esfuerzo)
        let opcion = pregunta?.opciones.first { $0.valor == perfil.tolerancia }
        return opcion.map { sesion.texto($0.texto) } ?? ""
    }

    private func respuesta(_ pregunta: Pregunta) -> String {
        let elegidas = FlujoCuestionario.elegidas(pregunta, respuestas: sesion.estado.respuestas)
        let textos = elegidas.compactMap { pregunta.opcion($0) }.map { sesion.texto($0.texto) }
        return textos.isEmpty ? T("perfil.sin-respuesta") : textos.joined(separator: "\n")
    }

    @ViewBuilder
    private func contenido(catalogo: Catalogo, perfil: Perfil) -> some View {
        let preguntas = FlujoCuestionario.preguntas(catalogo.cuestionario, respuestas: sesion.estado.respuestas)
        let ofrecerBloqueo = enFlujo && !ofertaDescartada && !sesion.estado.ajustes.bloqueo && sesion.bloqueoDisponible

        VStack(alignment: .leading, spacing: 0) {
            // Nivel y causas.
            HStack(alignment: .top, spacing: Tema.Hueco.m) {
                NivelMuro(nivel: perfil.riesgo, alto: 12)
                VStack(alignment: .leading, spacing: Tema.Hueco.xs) {
                    Text(Nombres.nivel(perfil.riesgo))
                        .font(Tema.Letra.titulo)
                        .foregroundStyle(Tema.Tinte.tinta)
                        .sinTruncar()
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("perfil.nivel")
                    ForEach(perfil.causas, id: \.self) { causa in
                        Text(sesion.texto(catalogo.cuestionario.causas.frase(causa)))
                            .font(Tema.Letra.cuerpo)
                            .foregroundStyle(Tema.Tinte.tinta2)
                            .sinTruncar()
                    }
                    if perfil.causas.isEmpty {
                        Text(T("perfil.sin-causas"))
                            .font(Tema.Letra.cuerpo)
                            .foregroundStyle(Tema.Tinte.tinta2)
                            .sinTruncar()
                    }
                }
                Spacer(minLength: 0)
            }
            .sobrePiedra()
            .padding(.top, Tema.Hueco.xs)

            VStack(alignment: .leading, spacing: Tema.Hueco.xxs) {
                Text(T("perfil.esfuerzo"))
                    .font(Tema.Letra.nota)
                    .foregroundStyle(Tema.Tinte.tinta3)
                Text(esfuerzo(catalogo, perfil: perfil))
                    .font(Tema.Letra.subtitulo)
                    .foregroundStyle(Tema.Tinte.tinta)
                    .sinTruncar()
            }
            .sobrePiedra(volteada: true)
            .padding(.top, Tema.Hueco.junta)
            .accessibilityElement(children: .combine)

            if perfil.sigilo {
                Aviso(simbolo: "eye", texto: T("aviso.ruptura")) {
                    BotonTexto(T("perfil.ver-ayuda")) {
                        ayuda = true
                    }
                    .accessibilityIdentifier("perfil.ayuda")
                }
                .padding(.top, Tema.Hueco.l)
            }

            Text(T("perfil.respuestas"))
                .font(Tema.Letra.titulo)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
                .padding(.top, Tema.Hueco.l)
                .padding(.bottom, Tema.Hueco.s)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: Tema.Hueco.junta) {
                ForEach(Array(preguntas.enumerated()), id: \.element.id) { indice, pregunta in
                    VStack(alignment: .leading, spacing: Tema.Hueco.xxs) {
                        Text(sesion.texto(pregunta.titulo))
                            .font(Tema.Letra.nota)
                            .foregroundStyle(Tema.Tinte.tinta3)
                            .sinTruncar()
                        Text(respuesta(pregunta))
                            .font(Tema.Letra.cuerpo)
                            .foregroundStyle(Tema.Tinte.tinta)
                            .sinTruncar()
                    }
                    .sobrePiedra(volteada: indice % 2 == 1)
                    .accessibilityElement(children: .combine)
                }
            }

            BotonTexto(T("perfil.cambiar")) {
                sesion.empezarCuestionario()
            }
            .padding(.top, Tema.Hueco.xs)
            .accessibilityIdentifier("perfil.cambiar")

            if ofrecerBloqueo {
                VStack(alignment: .leading, spacing: Tema.Hueco.xs) {
                    Text(T("bloqueo.oferta.titulo", nombreBiometria))
                        .font(Tema.Letra.subtitulo)
                        .foregroundStyle(Tema.Tinte.tinta)
                        .sinTruncar()
                    Text(T("bloqueo.nota"))
                        .font(Tema.Letra.nota)
                        .foregroundStyle(Tema.Tinte.tinta2)
                        .sinTruncar()
                    FilaAdaptable {
                        BotonSecundario(T("bloqueo.oferta.activar")) {
                            Task {
                                await sesion.fijarBloqueo(true)
                            }
                        }
                        .accessibilityIdentifier("perfil.bloqueo.activar")
                        BotonSecundario(T("bloqueo.oferta.ahora-no")) {
                            ofertaDescartada = true
                        }
                        .accessibilityIdentifier("perfil.bloqueo.ahora-no")
                    }
                    .padding(.top, Tema.Hueco.xs)
                }
                .sobrePiedra()
                .padding(.top, Tema.Hueco.l)
            }
        }
    }
}
