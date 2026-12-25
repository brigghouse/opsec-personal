//  Tema.swift · Parapeto
//  Tokens de diseño. Copiar tal cual a Parapeto/Componentes/ junto con Colores.xcassets
//  (los colorsets van dentro de Parapeto/Recursos/Assets.xcassets).
//  AVISO: escrito en Linux, sin compilar. El Constructor lo compila en CI y corrige lo
//  trivial sin cambiar valores. Los valores mandan; ver equipos/opsec/DISENO.md.

import SwiftUI
import UIKit

enum Tema {

    // MARK: Color (nombres = colorsets de Colores.xcassets, con variante clara y oscura)
    enum Tinte {
        static let suelo        = Color("suelo")
        static let losa         = Color("losa")
        static let losaHundida  = Color("losaHundida")
        static let tinta        = Color("tinta")
        static let tinta2       = Color("tinta2")
        static let tinta3       = Color("tinta3")
        static let piedra       = Color("piedra")
        static let sobrePiedra  = Color("sobrePiedra")
        static let borde        = Color("borde")
        static let junta        = Color("junta")
        static let lumbre       = Color("lumbre")
        static let sobreLumbre  = Color("sobreLumbre")
        static let lumbreSuave  = Color("lumbreSuave")
        static let sombra       = Color("sombra")
        static let sombraSuave  = Color("sombraSuave")
        static let borrar       = Color("borrar")
        static let sobreBorrar  = Color("sobreBorrar")
        static let borrarSuave  = Color("borrarSuave")
    }

    // MARK: Espaciado (múltiplos de 4 pt, más la junta de 6)
    enum Hueco {
        static let xxs: CGFloat = 4
        static let junta: CGFloat = 6     // entre piedras de un mismo grupo: se ve el suelo
        static let xs: CGFloat = 8
        static let s: CGFloat = 12
        static let m: CGFloat = 16
        static let margen: CGFloat = 20   // lateral de pantalla
        static let l: CGFloat = 24        // entre grupos
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
    }

    // MARK: Forma
    enum Forma {
        /// Esquinas de una piedra: dos amplias y dos cortas, en diagonal.
        static let cantoAmplio: CGFloat = 16
        static let cantoCorto: CGFloat = 9
        /// Esquinas de piedras pequeñas (filtros, marcas).
        static let cantoAmplioMenor: CGFloat = 10
        static let cantoCortoMenor: CGFloat = 6
        static let contorno: CGFloat = 1.5
        static let contornoSeleccion: CGFloat = 2
        static let altoBoton: CGFloat = 54
        static let altoFilaMinimo: CGFloat = 60
        static let tactilMinimo: CGFloat = 44
        static let rellenoPiedra: CGFloat = 16   // relleno interior de filas y avisos
    }

    // MARK: Letra (todo son estilos de texto: escalan con el tipo dinámico)
    enum Letra {
        static let titular   = Font.system(.largeTitle, design: .rounded).weight(.bold)
        static let titulo    = Font.system(.title2, design: .rounded).weight(.bold)
        static let subtitulo = Font.system(.headline, design: .rounded)            // semibold
        static let boton     = Font.system(.headline, design: .rounded)
        static let cuerpo    = Font.body
        static let nota      = Font.subheadline
        static let pie       = Font.footnote
        static let dato      = Font.system(.subheadline, design: .rounded).weight(.medium).monospacedDigit()
        static let numero    = Font.system(.headline, design: .rounded).weight(.bold).monospacedDigit()
        /// Interlineado extra del texto largo («Por qué», pasos).
        static let interlineadoLectura: CGFloat = 3
    }

    // MARK: Movimiento
    enum Gesto {
        /// Una piedra que se asienta: al marcar hecha, al seleccionar una opción.
        static let asentar = Animation.spring(response: 0.32, dampingFraction: 0.72)
        static let aparecer = Animation.easeOut(duration: 0.22)
        static let plegar = Animation.easeInOut(duration: 0.28)
        static let segundosBorrado: Double = 2.0
        /// Usar siempre a través de esta función para respetar «Reducir movimiento».
        static func si(_ reducir: Bool, _ animacion: Animation) -> Animation? {
            reducir ? .linear(duration: 0.12) : animacion
        }
    }

    // MARK: Barras del sistema con la letra redondeada
    /// Llamar una vez en `ParapetoApp.init()`.
    @MainActor static func aplicarAparienciaUIKit() {
        func redonda(_ estilo: UIFont.TextStyle, _ peso: UIFont.Weight) -> UIFont {
            let base = UIFont.preferredFont(forTextStyle: estilo)
            let descriptor = base.fontDescriptor.withDesign(.rounded)?
                .addingAttributes([.traits: [UIFontDescriptor.TraitKey.weight: peso]]) ?? base.fontDescriptor
            return UIFont(descriptor: descriptor, size: 0)
        }
        let barra = UINavigationBar.appearance()
        barra.largeTitleTextAttributes = [.font: redonda(.largeTitle, .bold)]
        barra.titleTextAttributes = [.font: redonda(.headline, .semibold)]
    }
}

// MARK: - La forma de piedra

/// Rectángulo con dos esquinas amplias y dos cortas. `volteada` invierte la diagonal:
/// las filas pares e impares de un grupo se alternan para que el conjunto parezca asentado a mano.
struct Piedra: Shape {
    var volteada: Bool = false
    var amplio: CGFloat = Tema.Forma.cantoAmplio
    var corto: CGFloat = Tema.Forma.cantoCorto

    func path(in rect: CGRect) -> Path {
        let radios = volteada
            ? RectangleCornerRadii(topLeading: corto, bottomLeading: amplio, bottomTrailing: corto, topTrailing: amplio)
            : RectangleCornerRadii(topLeading: amplio, bottomLeading: corto, bottomTrailing: amplio, topTrailing: corto)
        return UnevenRoundedRectangle(cornerRadii: radios, style: .continuous).path(in: rect)
    }
}

extension View {
    /// Superficie estándar: una piedra de `losa` sin sombra ni borde.
    func sobrePiedra(_ relleno: Color = Tema.Tinte.losa, volteada: Bool = false) -> some View {
        self.padding(Tema.Forma.rellenoPiedra)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(relleno, in: Piedra(volteada: volteada))
    }
}
