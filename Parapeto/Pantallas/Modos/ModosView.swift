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
        FilaConSimbolo(simbolo: Nombres.simbolo(modo: modo.id)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Nombres.enLista(modo, sesion.idioma))
                Text(detalle)
                    .font(.footnote)
                    .foregroundStyle(Color.texto2)
            }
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

/// Detalle de una situación: resumen, aviso y fases con tareas marcables.
struct ModoDetalleView: View {
    let idModo: String

    @Environment(Sesion.self) private var sesion
    @State private var desplegados: Set<String> = []
    @State private var ayuda = false

    var body: some View {
        Group {
            if let catalogo = sesion.catalogo, let modo = catalogo.modo(idModo) {
                detalle(modo, catalogo: catalogo)
            } else {
                ErrorCatalogoView()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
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
                        .foregroundStyle(Color.texto2)
                }
                .comoTitulo()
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
            }
            // Con alguien controlando el teléfono, primero la ayuda: aquí hay tareas que esa persona notaría.
            if sesion.perfil?.sigilo == true {
                Section {
                    FilaAviso(T("aviso.modo-se-nota"), simbolo: "eye")
                        .accessibilityIdentifier("modo.aviso.seNota")
                    Button(T("perfil.ver-ayuda")) { ayuda = true }
                        .accessibilityIdentifier("modo.ayuda.seNota")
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
        .sheet(isPresented: $ayuda) { HojaAyuda() }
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
                            .foregroundStyle(hecho ? Color.texto2 : Color.primary)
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
                            .foregroundStyle(Color.texto2)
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
