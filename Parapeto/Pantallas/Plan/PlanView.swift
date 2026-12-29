import SwiftUI
import Nucleo

/// P4 · Plan: lo hecho por áreas y las tareas en orden. Los anillos filtran por área.
struct PlanView: View {
    @Environment(Sesion.self) private var sesion
    @Environment(\.dynamicTypeSize) private var tipo
    @State private var filtro: Area?
    @State private var desplegados: Set<Tramo> = []
    @State private var ayuda = false

    /// Los que se leen enteros en esta pantalla, en orden. El resto va en su propia lista.
    private static let enPantalla: [Tramo] = [.empieza, .tocaRevisar, .despues, .conCuidado]
    private static let aparte: [Tramo] = [.masAdelante, .hechas, .descartadas]
    /// Tareas que se ven de un tramo largo antes de «Mostrar más».
    private static let visibles = 5

    var body: some View {
        Group {
            if let catalogo = sesion.catalogo, let plan = sesion.plan, let perfil = sesion.perfil {
                lista(plan: plan, perfil: perfil, catalogo: catalogo)
            } else if sesion.catalogo == nil {
                ErrorCatalogoView()
            } else {
                vacio
            }
        }
        .navigationTitle(T("pestana.plan"))
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $ayuda) { HojaAyuda() }
    }

    private func lista(plan: Plan, perfil: Perfil, catalogo: Catalogo) -> some View {
        List {
            if sesion.falloGuardado {
                Section {
                    Label(T("plan.fallo-guardar"), systemImage: "exclamationmark.circle")
                        .foregroundStyle(.red)
                }
            }
            resumen(plan: plan, perfil: perfil)
            modosActivos(catalogo)
            if todoHecho(plan) {
                logro
            }
            tramos(plan)
            aparte(plan)
        }
        .listStyle(.insetGrouped)
    }

    private func medidas(_ plan: Plan, en tramo: Tramo) -> [MedidaPlan] {
        plan.medidas(en: tramo).filter { filtro == nil || $0.medida.area == filtro }
    }

    // MARK: Resumen

    private func resumen(plan: Plan, perfil: Perfil) -> some View {
        let cuenta = filtro.map { plan.cuenta(en: $0) } ?? (hechas: plan.hechasCuenta, total: plan.totalCuenta)
        let detalle = filtro.map { T("plan.hechas-en", Nombres.area($0)) } ?? T("plan.hechas")

        return Section {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(T("plan.progreso", cuenta.hechas, cuenta.total))
                        .font(.title2.bold())
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text(detalle)
                        .font(.subheadline)
                        .foregroundStyle(Color.texto2)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(T("plan.progreso", cuenta.hechas, cuenta.total) + " " + detalle)
                .accessibilityIdentifier("plan.progreso")
                anillos(plan)
            }
            .padding(.vertical, 6)

            NavigationLink(value: Ruta.perfil) {
                LabeledContent(T("perfil.titulo"), value: Nombres.nivel(perfil.riesgo))
            }
            .accessibilityIdentifier("plan.nivel")
        }
    }

    private func anillos(_ plan: Plan) -> some View {
        let areas = Area.allCases.filter { plan.cuenta(en: $0).total > 0 }
        let columnas = Array(repeating: GridItem(.flexible(), spacing: 0), count: tipo.isAccessibilitySize ? 3 : max(areas.count, 1))

        return LazyVGrid(columns: columnas, spacing: 12) {
            ForEach(areas, id: \.self) { area in
                let cuenta = plan.cuenta(en: area)
                Button {
                    withAnimation { filtro = filtro == area ? nil : area }
                } label: {
                    AnilloArea(area: area, hechas: cuenta.hechas, total: cuenta.total, elegida: filtro == area)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(Nombres.area(area))
                .accessibilityValue(T("plan.progreso.a11y", cuenta.hechas, cuenta.total))
                .accessibilityHint(T("plan.filtrar.a11y"))
                .accessibilityAddTraits(filtro == area ? .isSelected : [])
                .accessibilityIdentifier("plan.filtro.\(area.rawValue)")
            }
        }
    }

    // MARK: Situaciones activas

    @ViewBuilder
    private func modosActivos(_ catalogo: Catalogo) -> some View {
        let activos = sesion.estado.modosActivos.compactMap { catalogo.modo($0.modo) }
        if !activos.isEmpty {
            Section {
                ForEach(activos) { modo in
                    NavigationLink(value: Ruta.modo(modo.id)) {
                        FilaModo(modo: modo, catalogo: catalogo)
                    }
                    .accessibilityIdentifier("plan.modo.\(modo.id)")
                }
            }
        }
    }

    // MARK: Tramos

    @ViewBuilder
    private func tramos(_ plan: Plan) -> some View {
        ForEach(Self.enPantalla, id: \.self) { tramo in
            let lista = medidas(plan, en: tramo)
            if !lista.isEmpty {
                let entero = tramo == .empieza || desplegados.contains(tramo) || lista.count <= Self.visibles + 1
                let minutos = lista.reduce(0) { $0 + $1.medida.minutos }

                Section {
                    // Quien controla el teléfono notaría estos cambios: no se proponen, se deriva a quien sabe.
                    if tramo == .conCuidado {
                        FilaAviso(T("aviso.conCuidado"), simbolo: "eye")
                            .accessibilityIdentifier("plan.aviso.conCuidado")
                        Button(T("perfil.ver-ayuda")) { ayuda = true }
                            .accessibilityIdentifier("plan.ayuda.conCuidado")
                    } else {
                        ForEach(entero ? lista : Array(lista.prefix(Self.visibles))) { elemento in
                            FilaPlan(elemento: elemento, tramo: tramo)
                        }
                    }
                    if !entero, tramo != .conCuidado {
                        Button(T("plan.mostrar-mas", lista.count - Self.visibles)) {
                            withAnimation { _ = desplegados.insert(tramo) }
                        }
                        .accessibilityIdentifier("plan.mas.\(tramo.rawValue)")
                    }
                } header: {
                    CabeceraSeccion(
                        titulo: Nombres.tramo(tramo),
                        dato: tramo == .empieza ? Nombres.minutos(minutos) : "\(lista.count)",
                        datoAccesible: tramo == .empieza
                            ? T("medida.minutos.a11y", minutos)
                            : T("tramo.recuento.a11y", lista.count)
                    )
                    .accessibilityIdentifier("plan.tramo.\(tramo.rawValue)")
                }
                .headerProminence(.increased)
            }
        }
    }

    @ViewBuilder
    private func aparte(_ plan: Plan) -> some View {
        let conAlgo = Self.aparte.filter { !medidas(plan, en: $0).isEmpty }
        if !conAlgo.isEmpty {
            Section {
                ForEach(conAlgo, id: \.self) { tramo in
                    NavigationLink(value: Ruta.tareas(tramo, filtro)) {
                        LabeledContent(Nombres.tramo(tramo), value: "\(medidas(plan, en: tramo).count)")
                    }
                    .accessibilityIdentifier("plan.tramo.\(tramo.rawValue)")
                }
            }
        }
    }

    // MARK: Estados

    private func todoHecho(_ plan: Plan) -> Bool {
        plan.empieza.isEmpty && plan.despues.isEmpty && plan.conCuidado.isEmpty
            && plan.tocaRevisar.isEmpty && !plan.hechas.isEmpty
    }

    private var logro: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text(T("plan.logro.titulo"))
                    .font(.headline)
                Text(T("plan.logro.texto"))
                    .font(.subheadline)
                    .foregroundStyle(Color.texto2)
            }
            Button(T("plan.logro.revisar")) {
                sesion.empezarCuestionario()
            }
            .accessibilityIdentifier("plan.revisar")
        }
    }

    /// Sin preguntas respondidas, o a medias.
    private var vacio: some View {
        ContentUnavailableView {
            Label(T("plan.vacio.titulo"), systemImage: "checklist")
        } description: {
            Text(T("plan.vacio.texto"))
        } actions: {
            BotonPrincipal(sesion.cuestionarioEmpezado ? T("plan.vacio.seguir") : T("bienvenida.empezar")) {
                sesion.empezarCuestionario()
            }
            .fixedSize()
            .accessibilityIdentifier("plan.empezar")
        }
    }
}

/// Un tramo entero en su propia pantalla: «Más adelante», «Hechas» o «No me aplican».
struct TareasView: View {
    let tramo: Tramo
    let area: Area?

    @Environment(Sesion.self) private var sesion

    var body: some View {
        let lista = (sesion.plan?.medidas(en: tramo) ?? []).filter { area == nil || $0.medida.area == area }
        List(lista) { elemento in
            FilaPlan(elemento: elemento, tramo: tramo)
        }
        .listStyle(.insetGrouped)
        .overlay {
            if lista.isEmpty {
                ContentUnavailableView(T("tareas.vacio"), systemImage: "checklist")
            }
        }
        .navigationTitle(Nombres.tramo(tramo))
        .navigationBarTitleDisplayMode(.inline)
    }
}
