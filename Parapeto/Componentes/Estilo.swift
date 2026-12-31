import SwiftUI

extension Color {
    /// El único tinte de la app (AccentColor).
    static let marca = Color("AccentColor")
    /// Texto secundario. El gris del sistema se queda en 3,4:1 sobre blanco; este llega a AA.
    static let texto2 = Color("texto2")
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

/// Texto de un botón sin fondo. El alto va dentro: puesto por fuera del botón solo reserva hueco y no responde al dedo.
struct RotuloEnlace: View {
    let titulo: String

    init(_ titulo: String) { self.titulo = titulo }

    var body: some View {
        Text(titulo)
            .multilineTextAlignment(.center)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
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
            // Fijo sobre el contenido: con la letra más grande taparía media pantalla.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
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
        FilaConSimbolo(simbolo: simbolo) {
            Text(texto)
                .font(.subheadline)
        }
    }
}

/// Símbolo y texto alineados arriba. Con la letra de accesibilidad, el símbolo pasa encima:
/// al lado, el texto se partiría palabra a palabra.
struct FilaConSimbolo<Contenido: View>: View {
    let simbolo: String
    private let contenido: Contenido

    @Environment(\.dynamicTypeSize) private var tipo

    init(simbolo: String, @ViewBuilder contenido: () -> Contenido) {
        self.simbolo = simbolo
        self.contenido = contenido()
    }

    var body: some View {
        let disposicion = tipo.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
        disposicion {
            Image(systemName: simbolo)
                .imageScale(.large)
                .foregroundStyle(Color.marca)
                .frame(width: tipo.isAccessibilitySize ? nil : 30)
                .accessibilityHidden(true)
            contenido
        }
    }
}

extension View {
    /// Título de una pantalla de detalle dentro de la lista, sin celda. El margen evita que la
    /// esquina redondeada de la celda recorte la primera letra.
    func comoTitulo() -> some View {
        self.frame(maxWidth: .infinity, alignment: .leading)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
    }

    /// Una cápsula de vidrio al pie, para un estado con su acción.
    @ViewBuilder
    func sobreVidrio() -> some View {
        let forma = RoundedRectangle(cornerRadius: 28, style: .continuous)
        if #available(iOS 26.0, *) {
            glassEffect(.regular, in: forma)
        } else {
            background(.regularMaterial, in: forma)
        }
    }
}

/// Cabecera de sección con un dato a la derecha («Empieza por aquí», «18 min»).
struct CabeceraSeccion: View {
    let titulo: String
    var dato: String?
    var datoAccesible: String?

    @Environment(\.dynamicTypeSize) private var tipo

    var body: some View {
        let disposicion = tipo.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        disposicion {
            Text(titulo)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let dato {
                Text(dato)
                    .font(.subheadline)
                    .fontWeight(.regular)
                    .monospacedDigit()
                    .foregroundStyle(Color.texto2)
                    .accessibilityLabel(datoAccesible ?? dato)
            }
        }
    }
}
