import SwiftUI

extension Color {
    /// El único tinte de la app (AccentColor).
    static let marca = Color("AccentColor")
    /// Texto o símbolo sobre un relleno del tinte.
    static let sobreMarca = Color("sobreTinte")
}

/// La acción principal de una pantalla. Una como máximo.
struct BotonPrincipal: View {
    let titulo: String
    let accion: () -> Void

    init(_ titulo: String, accion: @escaping () -> Void) {
        self.titulo = titulo
        self.accion = accion
    }

    private var boton: some View {
        Button(action: accion) {
            Text(titulo)
                .fontWeight(.semibold)
                .foregroundStyle(Color.sobreMarca)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 28)
        }
        .controlSize(.large)
        .buttonBorderShape(.capsule)
        .tint(Color.marca)
    }

    var body: some View {
        if #available(iOS 26.0, *) {
            boton.buttonStyle(.glassProminent)
        } else {
            boton.buttonStyle(.borderedProminent)
        }
    }
}

extension View {
    /// Acciones fijas al pie, con el efecto de borde del sistema.
    @ViewBuilder
    func pieFijo<Pie: View>(@ViewBuilder _ pie: () -> Pie) -> some View {
        let contenido = VStack(spacing: 12) { pie() }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
        if #available(iOS 26.0, *) {
            safeAreaBar(edge: .bottom) { contenido }
        } else {
            safeAreaInset(edge: .bottom, spacing: 0) { contenido.background(.bar) }
        }
    }
}

/// Texto para leer con sus acciones al pie. Con la letra más grande, las acciones pasan al
/// final del texto: fijas, lo taparían.
struct PantallaLectura<Contenido: View, Pie: View>: View {
    @Environment(\.dynamicTypeSize) private var tipo
    private let contenido: Contenido
    private let pie: Pie

    init(@ViewBuilder contenido: () -> Contenido, @ViewBuilder pie: () -> Pie) {
        self.contenido = contenido()
        self.pie = pie()
    }

    private func texto(conPie: Bool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                contenido
                if conPie {
                    VStack(spacing: 12) { pie }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 24)
        }
    }

    var body: some View {
        if tipo >= .accessibility3 {
            texto(conPie: true)
        } else {
            texto(conPie: false).pieFijo { pie }
        }
    }
}

/// Un aviso dentro de una lista: símbolo y texto entero, sin colores de alarma.
struct FilaAviso: View {
    let simbolo: String
    let texto: String

    init(_ texto: String, simbolo: String) {
        self.texto = texto
        self.simbolo = simbolo
    }

    var body: some View {
        Label {
            Text(texto)
                .font(.subheadline)
        } icon: {
            Image(systemName: simbolo)
                .foregroundStyle(Color.marca)
        }
    }
}

/// Cabecera de sección con un dato a la derecha («Empieza por aquí», «18 min»).
struct CabeceraSeccion: View {
    let titulo: String
    var dato: String?
    var datoAccesible: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(titulo)
            Spacer(minLength: 8)
            if let dato {
                Text(dato)
                    .font(.subheadline)
                    .fontWeight(.regular)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(datoAccesible ?? dato)
            }
        }
    }
}
