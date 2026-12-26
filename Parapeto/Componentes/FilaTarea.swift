import SwiftUI
import Nucleo

/// Lo que dice la marca de una fila. Nunca depende solo del color.
enum MarcaClase: Equatable {
    case pendiente
    case hecha
    case noAplica
    case pospuesta

    var nombre: String {
        switch self {
        case .pendiente: return T("estado.pendiente")
        case .hecha: return T("estado.hecha")
        case .noAplica: return T("estado.noAplica")
        case .pospuesta: return T("estado.pospuesta")
        }
    }

    var simbolo: String {
        switch self {
        case .pendiente: return "circle"
        case .hecha: return "checkmark.circle.fill"
        case .noAplica: return "minus.circle"
        case .pospuesta: return "clock"
        }
    }
}

/// El círculo de una tarea, como en Recordatorios: se toca y queda hecha.
struct BotonMarca: View {
    let marca: MarcaClase
    let titulo: String
    let accion: () -> Void

    var body: some View {
        Button {
            withAnimation { accion() }
        } label: {
            Image(systemName: marca.simbolo)
                .font(.title2)
                .foregroundStyle(marca == .hecha ? Color.marca : Color(.systemGray2))
                .contentTransition(.symbolEffect(.replace))
                .frame(minWidth: 32, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(titulo + ". " + marca.nombre)
        .accessibilityHint(marca == .pendiente ? T("tarea.marcar.a11y") : T("tarea.desmarcar.a11y"))
    }
}

/// Una medida en una lista: el círculo la marca; el resto de la fila la abre.
struct FilaTarea: View {
    let medida: Medida
    let marca: MarcaClase
    var notas: [String] = []
    let id: String

    @Environment(Sesion.self) private var sesion

    private var datos: String {
        var partes = [Nombres.minutos(medida.minutos)]
        if medida.coste > 1 { partes.append(Nombres.coste(medida.coste)) }
        return Nombres.enLinea(partes + notas)
    }

    private var datosAccesibles: String {
        Nombres.enLinea([
            Nombres.area(medida.area), T("medida.minutos.a11y", medida.minutos), Nombres.costeAccesible(medida.coste)
        ] + notas)
    }

    var body: some View {
        let titulo = sesion.texto(medida.titulo)
        HStack(spacing: 10) {
            BotonMarca(marca: marca, titulo: titulo) {
                sesion.marcar(medida.id, marca == .pendiente ? .hecha : .pendiente)
            }
            .accessibilityIdentifier("\(id).marca")
            NavigationLink(value: Ruta.medida(medida.id)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(titulo)
                        .foregroundStyle(marca == .hecha ? Color.secondary : Color.primary)
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Image(systemName: Nombres.simbolo(medida.area))
                            .imageScale(.small)
                            .accessibilityHidden(true)
                        Text(datos)
                            .accessibilityLabel(datosAccesibles)
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
            }
            .accessibilityIdentifier(id)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if marca == .pendiente {
                Button(T("medida.posponer")) {
                    withAnimation { sesion.marcar(medida.id, .pospuesta, dias: 7) }
                }
                .tint(Color(.systemGray))
            }
        }
    }
}

/// Una medida tal como la coloca el plan.
struct FilaPlan: View {
    let elemento: MedidaPlan
    let tramo: Tramo

    @Environment(Sesion.self) private var sesion

    private var marca: MarcaClase {
        switch tramo {
        case .hechas: return .hecha
        case .descartadas: return .noAplica
        default:
            if case .some(.pospuesta) = elemento.exclusion { return .pospuesta }
            return .pendiente
        }
    }

    private var notas: [String] {
        var notas: [String] = []
        if elemento.detectada, tramo != .hechas, tramo != .descartadas {
            notas.append(T("estado.detectada"))
        }
        switch tramo {
        case .conCuidado:
            notas.append(T("plan.se-nota"))
        case .tocaRevisar:
            if let fecha = sesion.situacion(elemento.id)?.fechaCambio {
                notas.append(T("plan.hecha-hace", fecha.formatted(.relative(presentation: .named))))
            }
        case .masAdelante:
            if let exclusion = elemento.exclusion {
                notas.append(Nombres.exclusion(exclusion))
            }
        default:
            break
        }
        return notas
    }

    var body: some View {
        FilaTarea(medida: elemento.medida, marca: marca, notas: notas, id: "plan.fila.\(elemento.id)")
    }
}
