import SwiftUI
import Nucleo

/// Un tramo con las medidas que pasan el filtro.
private struct TramoVisible: Identifiable {
    let tramo: Tramo
    let lista: [MedidaPlan]

    var id: String { tramo.rawValue }
}

/// P4 · Plan: el nivel, el muro de progreso, los modos activos, el filtro y los tramos.
struct PlanView: View {
    @Environment(Sesion.self) private var sesion
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var filtro: Area?
    @State private var abiertos: Set<Tramo> = []

    private static let plegables: Set<Tramo> = [.masAdelante, .hechas, .descartadas]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if let catalogo = sesion.catalogo, let plan = sesion.plan, let perfil = sesion.perfil {
                    cabecera(plan: plan, perfil: perfil)
                        .padding(.horizontal, Tema.Hueco.margen)
                    if sesion.falloGuardado {
                        Aviso(simbolo: "exclamationmark.circle", texto: T("plan.fallo-guardar"), clase: .error)
                            .padding(.top, Tema.Hueco.m)
                            .padding(.horizontal, Tema.Hueco.margen)
                    }
                    modosActivos(catalogo)
                        .padding(.horizontal, Tema.Hueco.margen)
                    if todoHecho(plan) {
                        logro
                            .padding(.horizontal, Tema.Hueco.margen)
                    }
                    FiltroArea(seleccion: $filtro, areas: Area.allCases)
                        .padding(.top, Tema.Hueco.margen)
                    tramos(plan)
                        .padding(.horizontal, Tema.Hueco.margen)
                } else if sesion.catalogo == nil {
                    ErrorCatalogoView()
                } else {
                    vacio
                        .padding(.horizontal, Tema.Hueco.margen)
                }
            }
            .padding(.bottom, Tema.Hueco.l)
        }
        .background(Tema.Tinte.suelo)
        .navigationTitle(T("pestana.plan"))
        .navigationBarTitleDisplayMode(.large)
    }

    private func todoHecho(_ plan: Plan) -> Bool {
        plan.empieza.isEmpty && plan.despues.isEmpty && plan.conCuidado.isEmpty
            && plan.tocaRevisar.isEmpty && !plan.hechas.isEmpty
    }

    // MARK: Cabecera

    @ViewBuilder
    private func cabecera(plan: Plan, perfil: Perfil) -> some View {
        let progreso = T("plan.progreso.a11y", plan.hechasCuenta, plan.totalCuenta)

        VStack(alignment: .leading, spacing: 0) {
            NavigationLink(value: Ruta.perfil) {
                HStack(spacing: Tema.Hueco.s) {
                    NivelMuro(nivel: perfil.riesgo, alto: 8)
                    Text(Nombres.nivel(perfil.riesgo))
                        .font(Tema.Letra.subtitulo)
                        .foregroundStyle(Tema.Tinte.tinta)
                    Image(systemName: "chevron.right")
                        .font(Tema.Letra.nota)
                        .foregroundStyle(Tema.Tinte.tinta3)
                        .accessibilityHidden(true)
                    Spacer(minLength: 0)
                }
                .frame(minHeight: Tema.Forma.tactilMinimo)
                .contentShape(Rectangle())
            }
            .buttonStyle(EstiloFila())
            .accessibilityHint(T("plan.nivel.a11y"))
            .accessibilityIdentifier("plan.nivel")

            VStack(alignment: .leading, spacing: Tema.Hueco.xs) {
                Hilada(total: plan.totalCuenta, hechas: plan.hechasCuenta)
                    .animation(Tema.Gesto.si(reducir, Tema.Gesto.asentar), value: plan.hechasCuenta)
                HStack(alignment: .firstTextBaseline, spacing: Tema.Hueco.junta) {
                    Text(T("plan.progreso", plan.hechasCuenta, plan.totalCuenta))
                        .font(Tema.Letra.numero)
                        .foregroundStyle(Tema.Tinte.tinta)
                    Text(T("plan.hechas"))
                        .font(Tema.Letra.nota)
                        .foregroundStyle(Tema.Tinte.tinta2)
                }
            }
            .padding(.top, Tema.Hueco.s)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(progreso)
            .accessibilityIdentifier("plan.hilada")
        }
    }

    // MARK: Modos activos

    @ViewBuilder
    private func modosActivos(_ catalogo: Catalogo) -> some View {
        let activos = sesion.estado.modosActivos.compactMap { catalogo.modo($0.modo) }
        if !activos.isEmpty {
            VStack(spacing: Tema.Hueco.junta) {
                ForEach(Array(activos.enumerated()), id: \.element.id) { indice, modo in
                    let progreso = Modos.progreso(de: modo, catalogo: catalogo, estado: sesion.estado)
                    let detalle = T("modo.progreso", progreso.fase, progreso.fases, progreso.hechos, progreso.total)
                    NavigationLink(value: Ruta.modo(modo.id)) {
                        HStack(spacing: Tema.Hueco.s) {
                            Image(systemName: Nombres.simbolo(modo: modo.id))
                                .font(Tema.Letra.subtitulo)
                                .foregroundStyle(Tema.Tinte.tinta2)
                                .frame(width: 28)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: Tema.Hueco.xxs) {
                                Text(sesion.texto(modo.titulo))
                                    .font(Tema.Letra.subtitulo)
                                    .foregroundStyle(Tema.Tinte.tinta)
                                    .sinTruncar()
                                Text(detalle)
                                    .font(Tema.Letra.dato)
                                    .foregroundStyle(Tema.Tinte.tinta2)
                                    .sinTruncar()
                            }
                            Spacer(minLength: Tema.Hueco.xs)
                            Image(systemName: "chevron.right")
                                .font(Tema.Letra.nota)
                                .foregroundStyle(Tema.Tinte.tinta3)
                                .accessibilityHidden(true)
                        }
                        .sobrePiedra(Tema.Tinte.lumbreSuave, volteada: indice % 2 == 1)
                        .contentShape(Piedra(volteada: indice % 2 == 1))
                    }
                    .buttonStyle(EstiloFila())
                    .accessibilityIdentifier("plan.modo.\(modo.id)")
                }
            }
            .padding(.top, Tema.Hueco.m)
        }
    }

    // MARK: Tramos

    private func marca(_ elemento: MedidaPlan, en tramo: Tramo) -> MarcaClase {
        switch tramo {
        case .hechas, .tocaRevisar:
            return .hecha
        case .descartadas:
            return .noAplica
        default:
            if case .some(.pospuesta) = elemento.exclusion { return .pospuesta }
            return elemento.detectada ? .detectada : .pendiente
        }
    }

    private func extras(_ elemento: MedidaPlan, en tramo: Tramo) -> [DatoFila] {
        var datos: [DatoFila] = []
        if elemento.detectada, tramo != .hechas, tramo != .descartadas {
            datos.append(DatoFila(simbolo: "iphone", texto: T("estado.detectada")))
        }
        switch tramo {
        case .conCuidado:
            datos.append(DatoFila(simbolo: "eye", texto: T("plan.se-nota")))
        case .tocaRevisar:
            if let fecha = sesion.situacion(elemento.id)?.fechaCambio {
                let hace = fecha.formatted(.relative(presentation: .named))
                datos.append(DatoFila(simbolo: nil, texto: T("plan.hecha-hace", hace)))
            }
        case .masAdelante:
            if let exclusion = elemento.exclusion {
                datos.append(DatoFila(simbolo: nil, texto: Nombres.exclusion(exclusion)))
            }
        default:
            break
        }
        return datos
    }

    @ViewBuilder
    private func tramos(_ plan: Plan) -> some View {
        let visibles: [TramoVisible] = Tramo.allCases.compactMap { tramo in
            let lista = plan.medidas(en: tramo).filter { filtro == nil || $0.medida.area == filtro }
            return lista.isEmpty ? nil : TramoVisible(tramo: tramo, lista: lista)
        }

        if visibles.isEmpty {
            Text(T("plan.filtro-vacio"))
                .font(Tema.Letra.cuerpo)
                .foregroundStyle(Tema.Tinte.tinta2)
                .sinTruncar()
                .padding(.top, Tema.Hueco.l)
        }
        ForEach(visibles) { visible in
            let tramo = visible.tramo
            let lista = visible.lista
            let plegable = Self.plegables.contains(tramo)
            let abierto = !plegable || abiertos.contains(tramo)
            let alPulsar: (() -> Void)? = plegable ? { alternar(tramo) } : nil

            CabeceraTramo(
                titulo: Nombres.tramo(tramo),
                recuento: lista.count,
                conPunto: tramo == .empieza,
                abierto: plegable ? abierto : nil,
                alPulsar: alPulsar
            )
            .padding(.top, Tema.Hueco.l)
            .padding(.bottom, Tema.Hueco.xs)
            .accessibilityIdentifier("plan.tramo.\(tramo.rawValue)")

            if abierto {
                if tramo == .conCuidado {
                    Aviso(simbolo: "eye", texto: T("aviso.conCuidado"))
                        .padding(.bottom, Tema.Hueco.junta)
                }
                ForEach(Array(lista.enumerated()), id: \.element.id) { indice, elemento in
                    let fila = FilaMedida(
                        titulo: sesion.texto(elemento.medida.titulo),
                        marca: marca(elemento, en: tramo),
                        area: elemento.medida.area,
                        minutos: elemento.medida.minutos,
                        coste: elemento.medida.coste,
                        extras: extras(elemento, en: tramo),
                        volteada: indice % 2 == 1
                    )
                    NavigationLink(value: Ruta.medida(elemento.id)) {
                        fila
                    }
                    .buttonStyle(EstiloFila())
                    .accessibilityLabel(fila.etiquetaAccesible)
                    .accessibilityIdentifier("plan.fila.\(elemento.id)")
                    .padding(.bottom, Tema.Hueco.junta)
                }
            }
        }
    }

    private func alternar(_ tramo: Tramo) {
        withAnimation(Tema.Gesto.si(reducir, Tema.Gesto.plegar)) {
            if abiertos.contains(tramo) {
                abiertos.remove(tramo)
            } else {
                abiertos.insert(tramo)
            }
        }
    }

    // MARK: Estados

    /// Todo hecho: la marca y una frase. Debajo siguen los tramos plegados.
    private var logro: some View {
        VStack(alignment: .leading, spacing: 0) {
            Abrigo(lado: 96)
            Text(T("plan.logro.titulo"))
                .font(Tema.Letra.titulo)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
                .padding(.top, Tema.Hueco.m)
                .accessibilityAddTraits(.isHeader)
            Text(T("plan.logro.texto"))
                .font(Tema.Letra.cuerpo)
                .foregroundStyle(Tema.Tinte.tinta2)
                .sinTruncar()
                .padding(.top, Tema.Hueco.xs)
            BotonSecundario(T("plan.logro.revisar")) {
                sesion.empezarCuestionario()
            }
            .padding(.top, Tema.Hueco.m)
            .accessibilityIdentifier("plan.revisar")
        }
        .padding(.top, Tema.Hueco.l)
    }

    /// Sin cuestionario, o con el cuestionario a medias.
    private var vacio: some View {
        VStack(alignment: .leading, spacing: 0) {
            Hilada(total: 12, hechas: 0)
            Text(T("plan.vacio.titulo"))
                .font(Tema.Letra.titulo)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
                .padding(.top, Tema.Hueco.l)
                .accessibilityAddTraits(.isHeader)
            Text(T("plan.vacio.texto"))
                .font(Tema.Letra.cuerpo)
                .foregroundStyle(Tema.Tinte.tinta2)
                .sinTruncar()
                .padding(.top, Tema.Hueco.xs)
            BotonPrincipal(sesion.cuestionarioEmpezado ? T("plan.vacio.seguir") : T("bienvenida.empezar")) {
                sesion.empezarCuestionario()
            }
            .padding(.top, Tema.Hueco.l)
            .accessibilityIdentifier("plan.empezar")
        }
        .padding(.top, Tema.Hueco.m)
    }
}
