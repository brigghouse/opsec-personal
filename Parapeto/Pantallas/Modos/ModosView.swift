import SwiftUI
import Nucleo

/// P6 · Modos: listas por fases para un momento concreto. Los símbolos son neutros: nada en
/// la lista debe delatar el tema a quien mire la pantalla de reojo.
struct ModosView: View {
    @Environment(Sesion.self) private var sesion
    @Environment(\.dynamicTypeSize) private var tipo

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(T("modos.texto"))
                    .font(Tema.Letra.cuerpo)
                    .foregroundStyle(Tema.Tinte.tinta2)
                    .sinTruncar()
                    .padding(.bottom, Tema.Hueco.m)

                if let catalogo = sesion.catalogo {
                    VStack(spacing: Tema.Hueco.junta) {
                        ForEach(Array(catalogo.modos.enumerated()), id: \.element.id) { indice, modo in
                            fila(modo, volteada: indice % 2 == 1)
                        }
                    }
                } else {
                    ErrorCatalogoView()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Tema.Hueco.margen)
            .padding(.bottom, Tema.Hueco.l)
        }
        .background(Tema.Tinte.suelo)
        .navigationTitle(T("pestana.modos"))
        .navigationBarTitleDisplayMode(.large)
    }

    private func fila(_ modo: Modo, volteada: Bool) -> some View {
        let activo = sesion.estado.modoActivo(modo.id) != nil
        return NavigationLink(value: Ruta.modo(modo.id)) {
            // Con la letra más grande, el símbolo va encima: al lado, parte las palabras.
            let disposicion = tipo.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Tema.Hueco.xs))
                : AnyLayout(HStackLayout(alignment: .top, spacing: Tema.Hueco.s))
            disposicion {
                Image(systemName: Nombres.simbolo(modo: modo.id))
                    .font(.system(size: 24))
                    .foregroundStyle(Tema.Tinte.tinta2)
                    .frame(width: 32, height: 32)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Tema.Hueco.xxs) {
                    Text(sesion.texto(modo.titulo))
                        .font(Tema.Letra.subtitulo)
                        .foregroundStyle(Tema.Tinte.tinta)
                        .sinTruncar()
                    Text(sesion.texto(modo.resumen))
                        .font(Tema.Letra.nota)
                        .foregroundStyle(Tema.Tinte.tinta2)
                        .sinTruncar()
                    if activo {
                        Text(T("modo.activo"))
                            .font(Tema.Letra.dato)
                            .foregroundStyle(Tema.Tinte.lumbre)
                    }
                }
                if !tipo.isAccessibilitySize {
                    Spacer(minLength: Tema.Hueco.xs)
                    Image(systemName: "chevron.right")
                        .font(Tema.Letra.nota)
                        .foregroundStyle(Tema.Tinte.tinta3)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .sobrePiedra(volteada: volteada)
            .contentShape(Piedra(volteada: volteada))
        }
        .buttonStyle(EstiloFila())
        .accessibilityIdentifier("modo.\(modo.id)")
    }
}

/// Detalle de un modo: aviso, fecha opcional, fases con elementos marcables y «Activar» o
/// «Terminar». El modo `ruptura` enseña antes su aviso a pantalla completa, una sola vez.
struct ModoDetalleView: View {
    let idModo: String

    @Environment(Sesion.self) private var sesion
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var fechaLocal: Date?
    @State private var desplegados: Set<String> = []
    @State private var ayuda = false

    private var esRuptura: Bool { idModo == "ruptura" }

    var body: some View {
        Group {
            if let catalogo = sesion.catalogo, let modo = catalogo.modo(idModo) {
                if esRuptura, !sesion.estado.ajustes.avisoRupturaVisto {
                    avisoRuptura(modo)
                } else {
                    detalle(modo, catalogo: catalogo)
                }
            } else {
                ErrorCatalogoView()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $ayuda) {
            NavigationStack {
                AyudaView(comoHoja: true)
            }
        }
    }

    // MARK: Aviso de ruptura

    private func avisoRuptura(_ modo: Modo) -> some View {
        PantallaConPie {
            Image(systemName: "hand.raised")
                .font(.system(size: 32))
                .foregroundStyle(Tema.Tinte.sombra)
                .padding(.top, Tema.Hueco.xxl)
                .accessibilityHidden(true)
            Text(T("ruptura.antes.titulo"))
                .font(Tema.Letra.titulo)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
                .padding(.top, Tema.Hueco.m)
                .accessibilityAddTraits(.isHeader)
            Text(sesion.texto(modo.aviso))
                .font(Tema.Letra.cuerpo)
                .lineSpacing(Tema.Letra.interlineadoLectura)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
                .padding(.top, Tema.Hueco.s)
        } pie: {
            BotonPrincipal(T("ruptura.antes.ayuda")) {
                ayuda = true
            }
            .accessibilityIdentifier("ruptura.ayuda")
            BotonSecundario(T("ruptura.antes.seguir")) {
                sesion.darAvisoRupturaPorVisto()
            }
            .accessibilityIdentifier("ruptura.seguir")
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
    }

    // MARK: Detalle

    private func detalle(_ modo: Modo, catalogo: Catalogo) -> some View {
        let activo = sesion.estado.modoActivo(modo.id)
        return PantallaConPie {
            Text(sesion.texto(modo.titulo))
                .font(Tema.Letra.titulo)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
                .padding(.top, Tema.Hueco.xs)
                .accessibilityAddTraits(.isHeader)
            Text(sesion.texto(modo.resumen))
                .font(Tema.Letra.cuerpo)
                .foregroundStyle(Tema.Tinte.tinta2)
                .sinTruncar()
                .padding(.top, Tema.Hueco.xs)
            Aviso(simbolo: "hand.raised", texto: sesion.texto(modo.aviso))
                .padding(.top, Tema.Hueco.m)
            filaFecha(modo, activo: activo)
                .padding(.top, Tema.Hueco.junta)

            ForEach(Array(modo.fases.enumerated()), id: \.element.id) { indice, fase in
                let elementos = Modos.elementos(de: fase, catalogo: catalogo, estado: sesion.estado)
                if !elementos.isEmpty {
                    CabeceraTramo(
                        titulo: sesion.texto(fase.titulo),
                        prefijo: T("modo.fase", indice + 1),
                        recuento: elementos.count
                    )
                    .padding(.top, Tema.Hueco.l)
                    .padding(.bottom, Tema.Hueco.xs)
                    ForEach(Array(elementos.enumerated()), id: \.element.id) { posicion, elemento in
                        filaElemento(elemento, volteada: posicion % 2 == 1)
                            .padding(.bottom, Tema.Hueco.junta)
                    }
                }
            }
        } pie: {
            if activo == nil {
                BotonPrincipal(T("modo.activar")) {
                    sesion.activar(modo: modo.id, fechaEvento: fechaLocal)
                }
                .accessibilityIdentifier("modo.\(modo.id).activar")
            } else {
                BotonSecundario(T("modo.terminar")) {
                    sesion.terminar(modo: modo.id)
                }
                .accessibilityIdentifier("modo.\(modo.id).terminar")
            }
            if esRuptura {
                BotonTexto(T("pestana.ayuda")) {
                    ayuda = true
                }
                .accessibilityIdentifier("ruptura.pie.ayuda")
                Text(T("ruptura.pie.nota"))
                    .font(Tema.Letra.pie)
                    .foregroundStyle(Tema.Tinte.tinta3)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .navigationTitle(Text(verbatim: ""))
    }

    /// Fecha del evento, opcional. Antes de activar se guarda en la vista; después, en el modo.
    @ViewBuilder
    private func filaFecha(_ modo: Modo, activo: ModoActivo?) -> some View {
        let fecha = activo != nil ? activo?.fechaEvento : fechaLocal
        let enlace = Binding<Date>(
            get: { fecha ?? sesion.ahora },
            set: { nueva in fijar(nueva, modo: modo, activo: activo != nil) }
        )

        HStack(spacing: Tema.Hueco.s) {
            Text(T("modo.fecha"))
                .font(Tema.Letra.cuerpo)
                .foregroundStyle(Tema.Tinte.tinta)
                .sinTruncar()
            Spacer(minLength: Tema.Hueco.xs)
            if fecha != nil {
                DatePicker(T("modo.fecha"), selection: enlace, displayedComponents: .date)
                    .labelsHidden()
                    .datePickerStyle(.compact)
                Button {
                    fijar(nil, modo: modo, activo: activo != nil)
                } label: {
                    Image(systemName: "xmark")
                        .frame(minWidth: Tema.Forma.tactilMinimo, minHeight: Tema.Forma.tactilMinimo)
                        .contentShape(Rectangle())
                }
                .buttonStyle(EstiloTexto(color: Tema.Tinte.tinta2))
                .accessibilityLabel(T("modo.fecha.quitar"))
            } else {
                BotonTexto(T("modo.fecha.poner")) {
                    fijar(sesion.ahora, modo: modo, activo: activo != nil)
                }
                .accessibilityIdentifier("modo.fecha.poner")
            }
        }
        .sobrePiedra(volteada: true)
    }

    private func fijar(_ fecha: Date?, modo: Modo, activo: Bool) {
        if activo {
            sesion.fijarFechaEvento(fecha, modo: modo.id)
        } else {
            fechaLocal = fecha
        }
    }

    @ViewBuilder
    private func filaElemento(_ elemento: ElementoResuelto, volteada: Bool) -> some View {
        switch elemento.clase {
        case .medida(let medida):
            let fila = FilaMedida(
                titulo: sesion.texto(medida.titulo),
                marca: elemento.hecho ? .hecha : (sesion.detectada(medida) ? .detectada : .pendiente),
                area: medida.area,
                minutos: medida.minutos,
                coste: medida.coste,
                extras: medida.visible ? [DatoFila(simbolo: "eye", texto: T("plan.se-nota"))] : [],
                volteada: volteada
            )
            NavigationLink(value: Ruta.medida(medida.id)) {
                fila
            }
            .buttonStyle(EstiloFila())
            .accessibilityLabel(fila.etiquetaAccesible)
            .accessibilityIdentifier("modo.fila.\(medida.id)")
        case .propio(let propio):
            filaPropio(propio, hecho: elemento.hecho, volteada: volteada)
        }
    }

    /// Elemento propio del modo: la marca se toca directamente; el título despliega el detalle.
    private func filaPropio(_ propio: ElementoPropio, hecho: Bool, volteada: Bool) -> some View {
        let abierto = desplegados.contains(propio.id)
        let titulo = sesion.texto(propio.titulo)
        let estado = hecho ? T("estado.hecha") : T("estado.pendiente")
        let etiquetaMarca: String = titulo + ". " + estado
        return VStack(alignment: .leading, spacing: Tema.Hueco.xs) {
            HStack(alignment: .center, spacing: Tema.Hueco.xxs) {
                Button {
                    withAnimation(Tema.Gesto.si(reducir, Tema.Gesto.asentar)) {
                        sesion.alternarPropio(propio.id)
                    }
                } label: {
                    MarcaEstado(clase: hecho ? .hecha : .pendiente)
                        .frame(minWidth: Tema.Forma.tactilMinimo, minHeight: Tema.Forma.tactilMinimo, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(EstiloFila())
                .accessibilityLabel(etiquetaMarca)
                .accessibilityHint(hecho ? T("modo.propio.desmarcar.a11y") : T("modo.propio.marcar.a11y"))
                .accessibilityIdentifier("modo.propio.\(propio.id)")

                Button {
                    withAnimation(Tema.Gesto.si(reducir, Tema.Gesto.plegar)) {
                        if abierto {
                            desplegados.remove(propio.id)
                        } else {
                            desplegados.insert(propio.id)
                        }
                    }
                } label: {
                    HStack(spacing: Tema.Hueco.xs) {
                        Text(titulo)
                            .font(Tema.Letra.subtitulo)
                            .foregroundStyle(Tema.Tinte.tinta)
                            .sinTruncar()
                        Spacer(minLength: Tema.Hueco.xs)
                        Image(systemName: "chevron.down")
                            .font(Tema.Letra.nota)
                            .foregroundStyle(Tema.Tinte.tinta3)
                            .rotationEffect(.degrees(abierto ? 180 : 0))
                            .accessibilityHidden(true)
                    }
                    .frame(minHeight: Tema.Forma.tactilMinimo)
                    .contentShape(Rectangle())
                }
                .buttonStyle(EstiloFila())
                .accessibilityValue(abierto ? T("tramo.abierto.a11y") : T("tramo.plegado.a11y"))
                .accessibilityIdentifier("modo.propio.\(propio.id).detalle")
            }
            if abierto {
                Text(sesion.texto(propio.detalle))
                    .font(Tema.Letra.cuerpo)
                    .lineSpacing(Tema.Letra.interlineadoLectura)
                    .foregroundStyle(Tema.Tinte.tinta2)
                    .sinTruncar()
            }
        }
        .padding(.horizontal, Tema.Forma.rellenoPiedra)
        .padding(.vertical, Tema.Hueco.xs)
        .frame(maxWidth: .infinity, minHeight: Tema.Forma.altoFilaMinimo, alignment: .leading)
        .background(Tema.Tinte.losa, in: Piedra(volteada: volteada))
    }
}
