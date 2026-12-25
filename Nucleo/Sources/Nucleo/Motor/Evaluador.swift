import Foundation

/// Evalúa las siete formas de condición de la sección 6.3 contra un perfil.
public enum Evaluador {
    public static func cumple(_ condicion: Condicion, perfil: Perfil) -> Bool {
        switch condicion {
        case .siempre:
            return true
        case .tiene(let senal):
            return perfil.senales.contains(senal)
        case .riesgoMin(let n):
            return perfil.riesgo >= n
        case .toleranciaMin(let n):
            return perfil.tolerancia >= n
        case .todos(let lista):
            return lista.allSatisfy { cumple($0, perfil: perfil) }
        case .alguno(let lista):
            return lista.contains { cumple($0, perfil: perfil) }
        case .no(let interior):
            return !cumple(interior, perfil: perfil)
        }
    }
}
