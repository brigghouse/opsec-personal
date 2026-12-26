import SwiftUI

/// Borrado rápido (DISENO 9.2): hoja de altura media con un botón de mantener pulsado dos
/// segundos. Mientras se mantiene, el muro de arriba se desmonta piedra a piedra. Con
/// VoiceOver o Control por botón no hay que mantener: el botón abre una confirmación.
struct BorradoView: View {
    @Environment(Sesion.self) private var sesion
    @Environment(\.dismiss) private var cerrar
    @Environment(\.accessibilityReduceMotion) private var reducir
    @Environment(\.accessibilityVoiceOverEnabled) private var vozActiva
    @Environment(\.accessibilitySwitchControlEnabled) private var controlPorBoton

    @Environment(\.dynamicTypeSize) private var tipo

    private static let piedrasTotales = 7

    @State private var progreso: CGFloat = 0
    @State private var piedras = BorradoView.piedrasTotales
    @State private var cuenta: Int?
    @State private var tarea: Task<Void, Never>?
    @State private var completado = false
    @State private var confirmando = false
    @State private var fallo = false
    @State private var golpe = 0

    private var sinMantener: Bool { vozActiva || controlPorBoton }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(T("borrado.titulo"))
                    .font(Tema.Letra.titulo)
                    .foregroundStyle(Tema.Tinte.tinta)
                    .sinTruncar()
                    .accessibilityAddTraits(.isHeader)
                Text(T("borrado.texto"))
                    .font(Tema.Letra.cuerpo)
                    .foregroundStyle(Tema.Tinte.tinta2)
                    .sinTruncar()
                    .padding(.top, Tema.Hueco.s)
                    .accessibilityIdentifier("borrado.texto")
                if fallo {
                    Aviso(simbolo: "exclamationmark.circle", texto: T("borrado.error"), clase: .error)
                        .padding(.top, Tema.Hueco.m)
                }
                Hilada(total: Self.piedrasTotales, hechas: piedras, porHilada: Self.piedrasTotales, alto: 12)
                    .padding(.top, Tema.Hueco.l)
                if sinMantener {
                    BotonBorrar(T("borrado.titulo")) {
                        confirmando = true
                    }
                    .padding(.top, Tema.Hueco.m)
                    .accessibilityIdentifier("borrado.mantener")
                } else {
                    botonMantener
                        .padding(.top, Tema.Hueco.m)
                }
                BotonTexto(T("comun.cancelar")) {
                    cerrar()
                }
                .frame(maxWidth: .infinity)
                .padding(.top, Tema.Hueco.xs)
                .accessibilityIdentifier("borrado.cancelar")
            }
            .padding(.horizontal, Tema.Hueco.margen)
            .padding(.top, Tema.Hueco.l)
            .padding(.bottom, Tema.Hueco.m)
        }
        .background(Tema.Tinte.suelo)
        .presentationDetents(tipo.isAccessibilitySize ? [.large] : [.medium, .large])
        .presentationDragIndicator(.visible)
        .sensoryFeedback(.warning, trigger: golpe)
        .confirmationDialog(T("borrado.titulo"), isPresented: $confirmando, titleVisibility: .visible) {
            Button(T("borrado.titulo"), role: .destructive) {
                borrar()
            }
            Button(T("comun.cancelar"), role: .cancel) {}
        } message: {
            Text(T("borrado.texto"))
        }
        .onDisappear {
            tarea?.cancel()
        }
    }

    private var textoMantener: String {
        if let cuenta {
            return T("borrado.cuenta", cuenta)
        }
        return T("borrado.mantener")
    }

    private func etiqueta(_ color: Color) -> some View {
        EtiquetaBoton(titulo: textoMantener, simbolo: "trash")
            .font(Tema.Letra.boton)
            .multilineTextAlignment(.center)
            .foregroundStyle(color)
            .padding(.horizontal, Tema.Hueco.m)
            .padding(.vertical, Tema.Hueco.s)
            .frame(maxWidth: .infinity, minHeight: Tema.Forma.altoBoton)
    }

    /// Piedra en contorno `borrar` que se rellena de izquierda a derecha mientras se mantiene.
    private var botonMantener: some View {
        ZStack {
            etiqueta(Tema.Tinte.borrar)
            etiqueta(Tema.Tinte.sobreBorrar)
                .background(Tema.Tinte.borrar)
                .mask(alignment: .leading) {
                    Rectangle()
                        .scaleEffect(x: progreso, y: 1, anchor: .leading)
                }
        }
        .background(Tema.Tinte.losa)
        .clipShape(Piedra())
        .overlay { Piedra().stroke(Tema.Tinte.borrar, lineWidth: Tema.Forma.contorno) }
        .contentShape(Piedra())
        .onLongPressGesture(minimumDuration: Tema.Gesto.segundosBorrado, maximumDistance: 80) {
            completar()
        } onPressingChanged: { dentro in
            if dentro {
                empezar()
            } else {
                soltar()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(T("borrado.titulo"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            confirmando = true
        }
        .accessibilityIdentifier("borrado.mantener")
    }

    private func empezar() {
        guard !completado else { return }
        fallo = false
        tarea?.cancel()
        if reducir {
            cuenta = 2
            tarea = Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                if !Task.isCancelled { cuenta = 1 }
            }
        } else {
            withAnimation(.linear(duration: Tema.Gesto.segundosBorrado)) {
                progreso = 1
            }
            tarea = Task { @MainActor in
                for quitadas in 1...Self.piedrasTotales {
                    try? await Task.sleep(for: .milliseconds(280))
                    if Task.isCancelled { return }
                    piedras = Self.piedrasTotales - quitadas
                }
            }
        }
    }

    private func soltar() {
        guard !completado else { return }
        tarea?.cancel()
        tarea = nil
        cuenta = nil
        piedras = Self.piedrasTotales
        withAnimation(.easeOut(duration: 0.2)) {
            progreso = 0
        }
    }

    private func completar() {
        guard !completado else { return }
        completado = true
        tarea?.cancel()
        tarea = nil
        piedras = 0
        borrar()
    }

    private func borrar() {
        golpe += 1
        if sesion.borrarTodo() {
            cerrar()
        } else {
            completado = false
            fallo = true
            cuenta = nil
            piedras = Self.piedrasTotales
            progreso = 0
        }
    }
}
