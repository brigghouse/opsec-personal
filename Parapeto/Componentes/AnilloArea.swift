import SwiftUI
import Nucleo

/// Lo que llevas hecho en un área: su símbolo dentro de un anillo y la cuenta debajo.
struct AnilloArea: View {
    let area: Area
    let hechas: Int
    let total: Int
    var elegida = false

    @ScaledMetric(relativeTo: .body) private var escala: CGFloat = 1

    private var lado: CGFloat { 46 * min(escala, 1.4) }

    private var parte: Double {
        total > 0 ? Double(hechas) / Double(total) : 0
    }

    var body: some View {
        VStack(spacing: 6) {
            anillo
            Text(verbatim: "\(hechas)/\(total)")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(elegida ? Color.primary : Color.secondary)
        }
    }

    private var anillo: some View {
        ZStack {
            Circle()
                .fill(elegida ? Color.marca : Color.clear)
                .padding(6)
            Circle()
                .stroke(Color(.systemFill), lineWidth: 5)
            Circle()
                .trim(from: 0, to: parte)
                .stroke(Color.marca, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Image(systemName: Nombres.simbolo(area))
                .font(.system(size: lado * 0.36, weight: .medium))
                .foregroundStyle(elegida ? Color.sobreMarca : Color.marca)
        }
        .frame(width: lado, height: lado)
        .padding(2.5)
    }
}
