//  Piezas.swift · Parapeto
//  Los cuatro dibujos propios de la app: Hilada (progreso), PilaCoste (coste en comodidad),
//  NivelMuro (nivel de riesgo) y Abrigo (la marca: el mismo dibujo que el icono).
//  Copiar a Parapeto/Componentes/. Depende de Tema.swift.
//  AVISO: escrito en Linux, sin compilar. Corregir lo trivial sin cambiar medidas.
//  Todos son decorativos para VoiceOver: quien los usa pone la etiqueta en el contenedor.

import SwiftUI

/// Muro de progreso. Una piedra por medida; las hechas, macizas; las pendientes, en contorno.
/// Se llena de abajo arriba y de izquierda a derecha, con las juntas contrapeadas.
struct Hilada: View {
    let total: Int
    let hechas: Int
    var porHilada: Int = 12
    var alto: CGFloat = 12
    var actual: Int? = nil          // índice resaltado con contorno lumbre (cuestionario)

    private static let patron: [CGFloat] = [5, 3, 4, 6, 3, 5, 4, 6, 4, 3, 5, 4]
    private static let junta: CGFloat = 3

    private var hiladas: Int { max(1, Int((Double(max(total, 1)) / Double(porHilada)).rounded(.up))) }

    var body: some View {
        Canvas { contexto, tamano in
            guard total > 0 else { return }
            for fila in 0..<hiladas {
                let primero = fila * porHilada
                let ultimo = min(primero + porHilada, total)
                // El ancho se reparte como si la hilada estuviera completa: la última no se estira.
                let pesos = (0..<porHilada).map { Self.patron[($0 + fila * 5) % Self.patron.count] }
                let pesoTotal = pesos.reduce(0, +)
                let util = tamano.width - Self.junta * CGFloat(porHilada - 1)
                let y = tamano.height - CGFloat(fila + 1) * alto - CGFloat(fila) * Self.junta
                var x: CGFloat = 0
                for indice in primero..<ultimo {
                    let ancho = util * pesos[indice - primero] / pesoTotal
                    let caja = CGRect(x: x, y: y, width: ancho, height: alto)
                    let radio = alto * 0.42
                    if indice < hechas {
                        contexto.fill(Path(roundedRect: caja, cornerRadius: radio, style: .continuous),
                                      with: .color(Tema.Tinte.piedra))
                    } else {
                        let dentro = caja.insetBy(dx: 0.75, dy: 0.75)
                        let color = (indice == actual) ? Tema.Tinte.lumbre : Tema.Tinte.borde
                        contexto.stroke(Path(roundedRect: dentro, cornerRadius: radio, style: .continuous),
                                        with: .color(color), lineWidth: Tema.Forma.contorno)
                    }
                    x += ancho + Self.junta
                }
            }
        }
        .frame(height: CGFloat(hiladas) * alto + CGFloat(hiladas - 1) * Self.junta)
        .accessibilityHidden(true)
    }
}

/// Coste en comodidad, de 1 a 3: un hito de tres piedras; se rellenan desde abajo.
/// Va SIEMPRE junto a su texto («Apenas se nota», «Cambia un hábito», «Molesta de verdad»).
struct PilaCoste: View {
    let coste: Int                  // 1...3
    private let anchos: [CGFloat] = [8, 12, 16]   // de arriba abajo

    var body: some View {
        VStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { fila in
                let llena = (3 - fila) <= coste
                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                    .fill(llena ? Tema.Tinte.piedra : Color.clear)
                    .overlay(RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                        .strokeBorder(llena ? Tema.Tinte.piedra : Tema.Tinte.borde, lineWidth: 1.25))
                    .frame(width: anchos[fila], height: 5)
            }
        }
        .frame(width: 16, height: 19)
        .accessibilityHidden(true)
    }
}

/// Nivel de riesgo, de 1 a 4: cuatro hiladas; se rellenan desde abajo tantas como el nivel.
/// Nunca en rojo. Va SIEMPRE junto al nombre del nivel.
struct NivelMuro: View {
    let nivel: Int                  // 1...4
    var alto: CGFloat = 10

    var body: some View {
        VStack(spacing: 3) {
            ForEach(0..<4, id: \.self) { fila in
                let hilada = 4 - fila                    // 4 arriba, 1 abajo
                HStack(spacing: 3) {
                    ForEach(0..<(hilada % 2 == 0 ? 2 : 3), id: \.self) { _ in
                        RoundedRectangle(cornerRadius: alto * 0.42, style: .continuous)
                            .fill(hilada <= nivel ? Tema.Tinte.piedra : Color.clear)
                            .overlay(RoundedRectangle(cornerRadius: alto * 0.42, style: .continuous)
                                .strokeBorder(hilada <= nivel ? Tema.Tinte.piedra : Tema.Tinte.borde,
                                              lineWidth: Tema.Forma.contorno))
                            .frame(height: alto)
                    }
                }
            }
        }
        .frame(width: alto * 5.6)
        .accessibilityHidden(true)
    }
}

/// La marca: siete piedras en herradura y la lumbre. Misma geometría que el icono
/// (Diseno/Icono/generar_icono.py), en coordenadas de 0 a 1.
struct Abrigo: View {
    var lado: CGFloat = 120
    var conLumbre: Bool = true

    // (centro x, centro y, giro en grados, largo, fondo, radio de esquina)
    private static let piedras: [(CGFloat, CGFloat, Double, CGFloat, CGFloat, CGFloat)] = [
        (0.3479, 0.7783, 213.56, 0.1602, 0.1328, 0.0488),
        (0.2291, 0.6500, 245.81, 0.1348, 0.1562, 0.0537),
        (0.2199, 0.4645, 280.41, 0.1855, 0.1309, 0.0469),
        (0.2981, 0.2881, 316.26, 0.1484, 0.1621, 0.0576),
        (0.4737, 0.2163, 351.40, 0.1777, 0.1348, 0.0488),
        (0.6519, 0.2321,  24.73, 0.1289, 0.1523, 0.0537),
        (0.7783, 0.3479,  56.44, 0.1602, 0.1270, 0.0469),
    ]
    private static let lumbreCentro: CGFloat = 0.5410
    private static let lumbreRadio: CGFloat = 0.0898

    var body: some View {
        Canvas { contexto, tamano in
            let u = min(tamano.width, tamano.height)
            for (cx, cy, giro, largo, fondo, esquina) in Self.piedras {
                let caja = CGRect(x: -largo * u / 2, y: -fondo * u / 2, width: largo * u, height: fondo * u)
                let forma = Path(roundedRect: caja, cornerRadius: esquina * u, style: .continuous)
                let colocada = forma.applying(
                    CGAffineTransform(translationX: cx * u, y: cy * u).rotated(by: giro * .pi / 180))
                contexto.fill(colocada, with: .color(Tema.Tinte.piedra))
            }
            if conLumbre {
                let r = Self.lumbreRadio * u
                let c = Self.lumbreCentro * u
                contexto.fill(Path(ellipseIn: CGRect(x: c - r, y: c - r, width: 2 * r, height: 2 * r)),
                              with: .color(Tema.Tinte.lumbre))
            }
        }
        .frame(width: lado, height: lado)
        .accessibilityHidden(true)
    }
}

/// El punto de lumbre: marca el único sitio de la pantalla por donde empezar.
struct PuntoLumbre: View {
    var diametro: CGFloat = 10
    var body: some View {
        Circle().fill(Tema.Tinte.lumbre).frame(width: diametro, height: diametro).accessibilityHidden(true)
    }
}
