import SwiftUI
import Nucleo

/// Una situación en una lista: símbolo neutro, título y por dónde va. Nada debe explicar el
/// tema a quien mire la pantalla de reojo: el resumen está dentro.
struct FilaModo: View {
    let modo: Modo
    let catalogo: Catalogo

    @Environment(Sesion.self) private var sesion

    private var detalle: String {
        let progreso = Modos.progreso(de: modo, catalogo: catalogo, estado: sesion.estado)
        if sesion.estado.modoActivo(modo.id) != nil {
            return T("modo.progreso", progreso.fase, progreso.fases, progreso.hechos, progreso.total)
        }
        return T("modo.tamano", progreso.fases, progreso.total)
    }

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(Nombres.enLista(modo, sesion.idioma))
                Text(detalle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: Nombres.simbolo(modo: modo.id))
                .foregroundStyle(Color.marca)
        }
        .padding(.vertical, 4)
    }
}

/// P6 · Situaciones: listas por fases para un momento concreto.
struct ModosView: View {
    @Environment(Sesion.self) private var sesion

    var body: some View {
        Group {
            if let catalogo = sesion.catalogo {
                List {
                    Section {
                        ForEach(catalogo.modos) { modo in
                            NavigationLink(value: Ruta.modo(modo.id)) {
                                FilaModo(modo: modo, catalogo: catalogo)
                            }
                            .accessibilityIdentifier("modo.\(modo.id)")
                        }
                    } footer: {
                        Text(T("modos.texto"))
                    }
                }
                .listStyle(.insetGrouped)
            } else {
                ErrorCatalogoView()
            }
        }
        .navigationTitle(T("pestana.modos"))
        .navigationBarTitleDisplayMode(.large)
    }
}

/// Detalle de una situación: resumen, aviso y fases con tareas marcables. `ruptura` enseña
/// antes su aviso a pantalla completa, una sola vez, y tiene la ayuda siempre a la vista.
struct ModoDetalleView: View {
    let idModo: String

    @Environment(Sesion.self) private var sesion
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
        .sheet(isPresented: $ayuda) { HojaAyuda() }
    }

    // MARK: Aviso de ruptura

    private func avisoRuptura(_ modo: Modo) -> some View {
        PantallaLectura {
            Text(T("ruptura.antes.titulo"))
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text(sesion.texto(modo.aviso))
                .font(.title3)
        } pie: {
            BotonPrincipal(T("ruptura.antes.ayuda")) {
                ayuda = true
            }
            .accessibilityIdentifier("ruptura.ayuda")
            Button(T("ruptura.antes.seguir")) {
                sesion.darAvisoRupturaPorVisto()
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier("ruptura.seguir")
        }
        .toolbar(.hidden, for: .tabBar)
    }

    // MARK: Detalle

    private func detalle(_ modo: Modo, catalogo: Catalogo) -> some View {
        let activo = sesion.estado.modoActivo(modo.id) != nil
        return List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(sesion.texto(modo.titulo))
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text(sesion.texto(modo.resumen))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 8, trailing: 4))
            }
            Section {
                FilaAviso(sesion.texto(modo.aviso), simbolo: "hand.raised")
                Button(activo ? T("modo.terminar") : T("modo.activar"), systemImage: activo ? "pin.slash" : "pin") {
                    withAnimation {
                        if activo {
                            sesion.terminar(modo: modo.id)
                        } else {
                            sesion.activar(modo: modo.id)
                        }
                    }
                }
                .accessibilityIdentifier("modo.\(modo.id).\(activo ? "terminar" : "activar")")
            } footer: {
                if esRuptura {
                    Text(T("ruptura.pie.nota"))
                }
            }
            ForEach(modo.fases) { fase in
                let elementos = Modos.elementos(de: fase, catalogo: catalogo, estado: sesion.estado)
                if !elementos.isEmpty {
                    let hechos = elementos.filter(\.hecho).count
                    Section {
                        ForEach(elementos) { fila($0) }
                    } header: {
                        CabeceraSeccion(
                            titulo: sesion.texto(fase.titulo),
                            dato: T("plan.progreso", hechos, elementos.count),
                            datoAccesible: T("plan.progreso.a11y", hechos, elementos.count)
                        )
                    }
                    .headerProminence(.increased)
                }
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
        .toolbar {
            if esRuptura {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(T("pestana.ayuda")) {
                        ayuda = true
                    }
                    .accessibilityIdentifier("ruptura.pie.ayuda")
                }
            }
        }
    }

    @ViewBuilder
    private func fila(_ elemento: ElementoResuelto) -> some View {
        switch elemento.clase {
        case .medida(let medida):
            FilaTarea(
                medida: medida,
                marca: elemento.hecho ? .hecha : .pendiente,
                notas: medida.visible ? [T("plan.se-nota")] : [],
                id: "modo.fila.\(medida.id)"
            )
        case .propio(let propio):
            filaPropio(propio, hecho: elemento.hecho)
        }
    }

    /// Tarea propia de la situación: el círculo la marca; el título despliega el detalle.
    private func filaPropio(_ propio: ElementoPropio, hecho: Bool) -> some View {
        let abierto = desplegados.contains(propio.id)
        let titulo = sesion.texto(propio.titulo)
        return HStack(alignment: .top, spacing: 10) {
            BotonMarca(marca: hecho ? .hecha : .pendiente, titulo: titulo) {
                sesion.alternarPropio(propio.id)
            }
            .accessibilityIdentifier("modo.propio.\(propio.id)")
            Button {
                withAnimation {
                    if abierto {
                        desplegados.remove(propio.id)
                    } else {
                        desplegados.insert(propio.id)
                    }
                }
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(titulo)
                            .foregroundStyle(hecho ? Color.secondary : Color.primary)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.down")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color(.tertiaryLabel))
                            .rotationEffect(.degrees(abierto ? 180 : 0))
                            .accessibilityHidden(true)
                    }
                    if abierto {
                        Text(sesion.texto(propio.detalle))
                            .font(.subheadline)
                            .foregroundStyle(Color.secondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .padding(.vertical, 11)
                .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityValue(abierto ? T("tramo.abierto.a11y") : T("tramo.plegado.a11y"))
            .accessibilityIdentifier("modo.propio.\(propio.id).detalle")
        }
    }
}
