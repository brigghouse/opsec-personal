import SwiftUI
import Nucleo

/// P5 · Medida: los pasos primero, para seguirlos mientras se va y se viene de los Ajustes
/// del iPhone. Cada paso se tacha al tocarlo.
struct MedidaView: View {
    let idMedida: String

    @Environment(Sesion.self) private var sesion
    @AccessibilityFocusState private var focoEnEstado: Bool
    @State private var salida: Salida?
    @State private var ayuda = false

    var body: some View {
        Group {
            if let catalogo = sesion.catalogo, let medida = catalogo.medida(idMedida) {
                List {
                    cabecera(medida)
                    avisos(medida)
                    pasos(medida)
                    motivos(medida, catalogo: catalogo)
                    fuentes(medida, catalogo: catalogo)
                }
                .listStyle(.insetGrouped)
                .listSectionSpacing(.compact)
                .navigationTitle(Nombres.area(medida.area))
                .pieFijo { pie }
                .toolbar {
                    if pendiente {
                        ToolbarItem(placement: .topBarTrailing) { menu }
                    }
                }
            } else {
                ErrorCatalogoView()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $ayuda) { HojaAyuda() }
        .toolbar(.hidden, for: .tabBar)
        .confirmaSalida($salida) { destino in
            sesion.abrir(destino)
        }
    }

    // MARK: Estado

    private var pendiente: Bool { textoEstado == nil }

    private var textoEstado: String? {
        guard let estado = sesion.situacion(idMedida) else { return nil }
        switch estado.situacion {
        case .hecha:
            return T("medida.estado.hecha", Nombres.fechaCorta(estado.fechaCambio))
        case .noAplica:
            return T("estado.noAplica")
        case .pospuesta:
            guard let hasta = estado.posponerHasta, hasta > sesion.ahora else { return nil }
            return T("exclusion.pospuesta", Nombres.fechaCorta(hasta))
        case .pendiente:
            return nil
        }
    }

    private var simboloEstado: String {
        switch sesion.situacion(idMedida)?.situacion {
        case .some(.noAplica): return "minus.circle"
        case .some(.pospuesta): return "clock"
        default: return "checkmark.circle.fill"
        }
    }

    private func marcar(_ situacion: Situacion, dias: Int? = nil) {
        withAnimation {
            sesion.marcar(idMedida, situacion, dias: dias)
        }
        if situacion != .pendiente { focoEnEstado = true }
    }

    // MARK: Apartados

    private func cabecera(_ medida: Medida) -> some View {
        let costeA11y = T("medida.minutos.a11y", medida.minutos) + ". " + Nombres.costeAccesible(medida.coste)
        return Section {
            VStack(alignment: .leading, spacing: 6) {
                Text(sesion.texto(medida.titulo))
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("medida.titulo")
                Text(Nombres.enLinea([Nombres.minutos(medida.minutos), Nombres.coste(medida.coste)]))
                    .font(.subheadline)
                    .foregroundStyle(Color.texto2)
                    .accessibilityLabel(costeA11y)
            }
            .comoTitulo()
        }
    }

    @ViewBuilder
    private func avisos(_ medida: Medida) -> some View {
        let exclusion = pendiente ? sesion.enPlan(medida.id)?.exclusion : nil
        let auto = sesion.detectada(medida) ? medida.autocomprobacion : nil
        if medida.aviso != nil || exclusion != nil || auto != nil {
            Section {
                if let texto = medida.aviso {
                    FilaAviso(sesion.texto(texto), simbolo: medida.visible ? "eye" : "hand.raised")
                        .accessibilityIdentifier("medida.aviso")
                }
                if medida.visible, sesion.perfil?.sigilo == true {
                    Button(T("perfil.ver-ayuda")) { ayuda = true }
                        .accessibilityIdentifier("medida.ayuda.seNota")
                }
                if let exclusion {
                    FilaAviso(Nombres.exclusion(exclusion), simbolo: "info.circle")
                }
                if let auto {
                    FilaAviso(T("medida.detectado.\(auto.rawValue)"), simbolo: "iphone")
                        .accessibilityIdentifier("medida.detectado")
                }
            }
        }
    }

    private func pasos(_ medida: Medida) -> some View {
        let vistos = sesion.pasosVistos[medida.id] ?? []
        return Section {
            ForEach(Array(medida.pasos.enumerated()), id: \.offset) { indice, paso in
                let visto = vistos.contains(indice)
                let texto = sesion.texto(paso)
                Button {
                    withAnimation { sesion.alternarPaso(indice, de: medida.id) }
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Image(systemName: visto ? "checkmark.circle.fill" : "\(indice + 1).circle")
                            .font(.title3)
                            .foregroundStyle(Color.marca)
                        Text(texto)
                            .foregroundStyle(visto ? Color.texto2 : Color.primary)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(T("medida.paso.a11y", indice + 1, texto))
                .accessibilityAddTraits(visto ? .isSelected : [])
                .accessibilityIdentifier("medida.paso.\(indice + 1)")
            }
        } header: {
            Text(T("medida.pasos"))
        } footer: {
            Text(T("medida.version"))
        }
        .headerProminence(.increased)
    }

    private func apartado(_ titulo: String, _ parrafos: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titulo)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(parrafos, id: \.self) { parrafo in
                Text(parrafo)
            }
        }
        .padding(.vertical, 4)
    }

    private func motivos(_ medida: Medida, catalogo: Catalogo) -> some View {
        let frases = sesion.enPlan(medida.id).map {
            Motivos.frases(para: $0, cuestionario: catalogo.cuestionario, idioma: sesion.idioma)
        } ?? [sesion.texto(catalogo.cuestionario.motivoBasico)]

        return Section {
            apartado(T("medida.comprobar"), [sesion.texto(medida.comprobacion)])
            apartado(T("medida.porque"), [sesion.texto(medida.porque)])
            apartado(T("medida.porque-a-ti"), frases)
            apartado(T("medida.coste"), [sesion.texto(medida.costeTexto)])
        }
    }

    @ViewBuilder
    private func fuentes(_ medida: Medida, catalogo: Catalogo) -> some View {
        let lista = medida.fuentes.compactMap { catalogo.fuente($0) }
        if !lista.isEmpty {
            Section {
                ForEach(lista) { fuente in
                    FilaFuente(fuente: fuente, idioma: sesion.idioma) {
                        salida = .enlace(fuente.url)
                    }
                }
            } header: {
                Text(T("medida.saber-mas"))
            }
            .headerProminence(.increased)
        }
    }

    // MARK: Acciones

    @ViewBuilder
    private var pie: some View {
        if let textoEstado {
            ViewThatFits(in: .horizontal) {
                HStack { estadoYDeshacer(textoEstado) }
                VStack(alignment: .leading) { estadoYDeshacer(textoEstado) }
            }
            .padding(.leading, 20)
            .padding(.trailing, 8)
            .frame(minHeight: 56)
            .sobreVidrio()
        } else {
            BotonPrincipal(T("medida.hecha")) {
                marcar(.hecha)
            }
            .accessibilityIdentifier("medida.hecha")
        }
    }

    @ViewBuilder
    private func estadoYDeshacer(_ texto: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: simboloEstado)
                .foregroundStyle(Color.marca)
            Text(texto)
        }
        .font(.headline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityFocused($focoEnEstado)
        .accessibilityIdentifier("medida.estado")
        Button {
            marcar(.pendiente)
        } label: {
            RotuloEnlace(T("medida.deshacer"))
                .padding(.horizontal, 12)
                .contentShape(.rect)
        }
        .accessibilityIdentifier("medida.deshacer")
    }

    private var menu: some View {
        Menu {
            Button(T("medida.posponer.dias", 7), systemImage: "clock") { marcar(.pospuesta, dias: 7) }
            Button(T("medida.posponer.dias", 30), systemImage: "calendar") { marcar(.pospuesta, dias: 30) }
            Button(T("estado.noAplica"), systemImage: "minus.circle") { marcar(.noAplica) }
        } label: {
            Label(T("medida.mas"), systemImage: "ellipsis")
        }
        .accessibilityIdentifier("medida.menu")
    }
}

/// Una guía citada bajo «Para saber más». Se abre en el navegador tras confirmar.
struct FilaFuente: View {
    let fuente: Fuente
    let idioma: Idioma
    var consultada = false
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(fuente.organizacion)
                        .foregroundStyle(Color.primary)
                    Text(fuente.titulo.valor(en: idioma))
                        .font(.footnote)
                        .foregroundStyle(Color.texto2)
                    if consultada {
                        Text(T("fuentes.licencia", fuente.consultada))
                            .font(.footnote)
                            .foregroundStyle(Color.texto2)
                    }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color(.tertiaryLabel))
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .accessibilityHint(T("fuente.abrir.a11y"))
        .accessibilityIdentifier("fuente.\(fuente.id)")
    }
}
