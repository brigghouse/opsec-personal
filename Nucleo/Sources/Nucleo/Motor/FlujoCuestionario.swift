import Foundation

/// Reglas del recorrido del cuestionario (sección 5 del plan), aquí para poder probarlas
/// sin interfaz: qué preguntas se hacen, por cuál se retoma y cuándo se puede avanzar.
public enum FlujoCuestionario {
    /// Señales de las opciones elegidas hasta ahora (sin valores por defecto).
    public static func senalesElegidas(_ cuestionario: Cuestionario, respuestas: Respuestas?) -> Set<String> {
        guard let respuestas else { return [] }
        var senales: Set<String> = []
        for pregunta in cuestionario.preguntas {
            for id in respuestas.elegidas[pregunta.id] ?? [] {
                if let senal = pregunta.opcion(id)?.senal { senales.insert(senal) }
            }
        }
        return senales
    }

    /// Preguntas que se hacen con estas respuestas: una pregunta con `soloSi` solo aparece
    /// si esa señal ya está elegida (P3 solo con `adversario:conocido`).
    public static func preguntas(_ cuestionario: Cuestionario, respuestas: Respuestas?) -> [Pregunta] {
        let senales = senalesElegidas(cuestionario, respuestas: respuestas)
        return cuestionario.preguntas.filter { pregunta in
            pregunta.soloSi.map { senales.contains($0) } ?? true
        }
    }

    /// Opciones marcadas en una pregunta.
    public static func elegidas(_ pregunta: Pregunta, respuestas: Respuestas?) -> [String] {
        (respuestas?.elegidas[pregunta.id] ?? []).filter { pregunta.opcion($0) != nil }
    }

    /// Se puede pulsar «Siguiente»: hay al menos el mínimo de opciones.
    public static func cumpleMinimo(_ pregunta: Pregunta, respuestas: Respuestas?) -> Bool {
        elegidas(pregunta, respuestas: respuestas).count >= pregunta.minimo
    }

    /// Ya no caben más opciones en una pregunta múltiple con máximo.
    public static func maximoAlcanzado(_ pregunta: Pregunta, respuestas: Respuestas?) -> Bool {
        guard pregunta.tipo == .multiple, let maximo = pregunta.maximo else { return false }
        return elegidas(pregunta, respuestas: respuestas).count >= maximo
    }

    /// Índice, dentro de `preguntas(_:respuestas:)`, de la primera pregunta que nadie ha
    /// contestado ni saltado (su clave no existe en `elegidas`). Si todas lo están, `nil`.
    public static func primeraSinResponder(_ cuestionario: Cuestionario, respuestas: Respuestas?) -> Int? {
        let lista = preguntas(cuestionario, respuestas: respuestas)
        return lista.firstIndex { respuestas?.elegidas[$0.id] == nil }
    }

    /// Quita las respuestas de preguntas que ya no se hacen (P3 si se desmarca «alguien de
    /// mi entorno»), para que no cuenten en el perfil.
    public static func limpiar(_ respuestas: inout Respuestas, cuestionario: Cuestionario) {
        let visibles = Set(preguntas(cuestionario, respuestas: respuestas).map(\.id))
        for pregunta in cuestionario.preguntas where !visibles.contains(pregunta.id) {
            respuestas.elegidas[pregunta.id] = nil
        }
    }
}
