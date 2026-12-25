import SwiftUI
import Nucleo

/// P5 · Medida: por qué, por qué a ti, qué cuesta, los pasos, cómo comprobarlo y las
/// acciones. Marcar como hecha no cierra la pantalla.
struct MedidaView: View {
    let idMedida: String

    @Environment(Sesion.self) private var sesion
    @Environment(\.accessibilityReduceMotion) private var reducir
    @AccessibilityFocusState private var focoEnEstado: Bool
    @State private var salida: Salida?
    @State private var asentada = 0

    var body: some View {
        Group {
            if let catalogo = sesion.catalogo, let medida = catalogo.medida(idMedida) {
                ScrollView {
                    contenido(medida, catalogo: catalogo)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Tema.Hueco.margen)
                        .padding(.top, Tema.Hueco.xs)
                        .padding(.bottom, Tema.Hueco.xl)
                }
                .background(Tema.Tinte.suelo)
                .navigationTitle(Nombres.area(medida.area))
            } else {
                ErrorCatalogoView()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: asentada)
        .confirmaSalida($salida) { destino in
            sesion.abrir(destino)
        }
    }

    private func cabeceraApartado(_ clave: String) -> some View {
        Text(T(clave))
            .font(Tema.Letra.subtitulo)
            .foregroundStyle(Tema.Tinte.tinta)
            .sinTruncar()
            .padding(.top, Tema.Hueco.l)
            .padding(.bottom, Tema.Hueco.xs)
            .accessibilityAddTraits(.isHeader)
    }

    private func lectura(_ texto: String) -> some View {
        Text(texto)
            .font(Tema.Letra.cuerpo)
            .lineSpacing(Tema.Letra.interlineadoLectura)
            .foregroundStyle(Tema.Tinte.tinta)
            .sinTruncar()
    }

    private func motivos(_ medida: Medida, catalogo: Catalogo) -> [String] {
        if let elemento = sesion.enPlan(medida.id) {
            return Motivos.frases(para: elemento, cuestionario: catalogo.cuestionario, idioma: sesion.idioma)
        }
        return [sesion.texto(catalogo.cuestionario.motivoBasico)]
    }

    private func textoEstado(_ estado: EstadoMedida) -> String? {
        switch estado.situacion {
        case .hecha:
            return T("medida.estado.hecha", Nombres.fechaCorta(estado.fechaCambio))
        case .noAplica:
            return T("medida.estado.noAplica")
        case .pospuesta:
            guard let hasta = estado.posponerHasta, hasta > sesion.ahora else { return nil }
            return T("exclusion.pospuesta", Nombres.fechaCorta(hasta))
        case .pendiente:
            return nil
        }
    }

    private func simboloEstado(_ situacion: Situacion) -> String {
        switch situacion {
        case .hecha: return "checkmark"
        case .noAplica: return "minus"
        case .pospuesta: return "clock"
        case .pendiente: return "info.circle"
        }
    }

    private func marcar(_ situacion: Situacion, dias: Int? = nil) {
        withAnimation(Tema.Gesto.si(reducir, Tema.Gesto.asentar)) {
            sesion.marcar(idMedida, situacion, dias: dias)
        }
        if situacion == .hecha {
            asentada += 1
        }
        if situacion != .pendiente {
            focoEnEstado = true
        }
    }

    @ViewBuilder
    private func contenido(_ medida: Medida, catalogo: Catalogo) -> some View {
        let estado = sesion.situacion(medida.id)
        let aviso = estado.flatMap { textoEstado($0) }
        let enPlan = sesion.enPlan(medida.id)
        let costeA11y = T("medida.minutos.a11y", medida.minutos) + ". " + Nombres.costeAccesible(medida.coste)

        VStack(alignment: .leading, spacing: 0) {
            if let estado, let aviso {
                Aviso(simbolo: simboloEstado(estado.situacion), texto: aviso, clase: .neutro)
                    .accessibilityElement(children: .combine)
                    .accessibilityFocused($focoEnEstado)
                    .accessibilityIdentifier("medida.estado")
                    .padding(.bottom, Tema.Hueco.m)
            }

            Text(sesion.texto(medida.titulo))
                .font(Tema.Letra.titulo)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("medida.titulo")

            HStack(spacing: Tema.Hueco.xs) {
                Text(Nombres.minutos(medida.minutos))
                Text(verbatim: "·")
                PilaCoste(coste: medida.coste)
                Text(Nombres.coste(medida.coste))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(Tema.Letra.dato)
            .foregroundStyle(Tema.Tinte.tinta3)
            .padding(.top, Tema.Hueco.xs)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(costeA11y)

            if aviso == nil, let exclusion = enPlan?.exclusion {
                Aviso(simbolo: "info.circle", texto: Nombres.exclusion(exclusion))
                    .padding(.top, Tema.Hueco.m)
            }
            if sesion.detectada(medida), let auto = medida.autocomprobacion {
                Aviso(simbolo: "iphone", texto: T("medida.detectado.\(auto.rawValue)"))
                    .padding(.top, Tema.Hueco.m)
                    .accessibilityIdentifier("medida.detectado")
            }

            cabeceraApartado("medida.porque")
            lectura(sesion.texto(medida.porque))

            cabeceraApartado("medida.porque-a-ti")
            VStack(alignment: .leading, spacing: Tema.Hueco.xs) {
                ForEach(motivos(medida, catalogo: catalogo), id: \.self) { motivo in
                    HStack(alignment: .firstTextBaseline, spacing: Tema.Hueco.s) {
                        Rectangle()
                            .fill(Tema.Tinte.piedra)
                            .frame(width: 6, height: 6)
                            .offset(y: -3)
                            .accessibilityHidden(true)
                        lectura(motivo)
                    }
                }
            }

            cabeceraApartado("medida.coste")
            lectura(sesion.texto(medida.costeTexto))

            if let texto = medida.aviso {
                Aviso(simbolo: medida.visible ? "eye" : "hand.raised", texto: sesion.texto(texto))
                    .padding(.top, Tema.Hueco.l)
            }

            cabeceraApartado("medida.pasos")
            VStack(alignment: .leading, spacing: Tema.Hueco.m) {
                ForEach(Array(medida.pasos.enumerated()), id: \.offset) { indice, paso in
                    Paso(numero: indice + 1, texto: sesion.texto(paso))
                }
            }
            .sobrePiedra()
            Text(T("medida.version", catalogo.versionIOSPasos))
                .font(Tema.Letra.pie)
                .foregroundStyle(Tema.Tinte.tinta3)
                .sinTruncar()
                .padding(.top, Tema.Hueco.xs)

            cabeceraApartado("medida.comprobar")
            lectura(sesion.texto(medida.comprobacion))

            fuentes(medida, catalogo: catalogo)

            acciones(estado: estado)
                .padding(.top, Tema.Hueco.xl)
        }
    }

    @ViewBuilder
    private func fuentes(_ medida: Medida, catalogo: Catalogo) -> some View {
        let lista = medida.fuentes.compactMap { catalogo.fuente($0) }
        if !lista.isEmpty {
            cabeceraApartado("medida.saber-mas")
            VStack(spacing: Tema.Hueco.junta) {
                ForEach(Array(lista.enumerated()), id: \.element.id) { indice, fuente in
                    FilaFuente(fuente: fuente, idioma: sesion.idioma, volteada: indice % 2 == 1) {
                        salida = .enlace(fuente.url)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func acciones(estado: EstadoMedida?) -> some View {
        let pendiente = estado == nil
            || (estado?.situacion == .pospuesta && (estado?.posponerHasta ?? sesion.ahora) <= sesion.ahora)

        VStack(spacing: Tema.Hueco.xs) {
            if pendiente {
                BotonPrincipal(T("medida.hecha")) {
                    marcar(.hecha)
                }
                .accessibilityIdentifier("medida.hecha")

                Menu {
                    Button(T("medida.posponer.7")) { marcar(.pospuesta, dias: 7) }
                    Button(T("medida.posponer.30")) { marcar(.pospuesta, dias: 30) }
                } label: {
                    EtiquetaBoton(titulo: T("medida.posponer"))
                        .modifier(AspectoSecundario())
                }
                .accessibilityIdentifier("medida.posponer")

                BotonTexto(T("estado.noAplica")) {
                    marcar(.noAplica)
                }
                .accessibilityIdentifier("medida.no-aplica")
            } else {
                BotonSecundario(T("medida.deshacer"), simbolo: "arrow.uturn.backward") {
                    marcar(.pendiente)
                }
                .accessibilityIdentifier("medida.deshacer")
            }
        }
    }
}

/// Una guía citada bajo «Para saber más». Se abre en el navegador tras confirmar.
struct FilaFuente: View {
    let fuente: Fuente
    let idioma: Idioma
    var volteada = false
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            HStack(spacing: Tema.Hueco.s) {
                VStack(alignment: .leading, spacing: Tema.Hueco.xxs) {
                    Text(fuente.organizacion)
                        .font(Tema.Letra.subtitulo)
                        .foregroundStyle(Tema.Tinte.tinta)
                        .sinTruncar()
                    Text(fuente.titulo.valor(en: idioma))
                        .font(Tema.Letra.nota)
                        .foregroundStyle(Tema.Tinte.tinta2)
                        .sinTruncar()
                }
                Spacer(minLength: Tema.Hueco.xs)
                Image(systemName: "arrow.up.right")
                    .font(Tema.Letra.nota)
                    .foregroundStyle(Tema.Tinte.lumbre)
                    .accessibilityHidden(true)
            }
            .sobrePiedra(volteada: volteada)
            .contentShape(Piedra(volteada: volteada))
        }
        .buttonStyle(EstiloFila())
        .accessibilityHint(T("fuente.abrir.a11y"))
        .accessibilityIdentifier("fuente.\(fuente.id)")
    }
}
