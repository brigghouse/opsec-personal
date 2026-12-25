import Foundation

/// Convierte las señales de un `MedidaPlan` en las frases del «por qué a ti».
public enum Motivos {
    /// Una frase por señal con motivo en el cuestionario; si ninguna lo tiene (o la medida
    /// no tiene señales en común con el perfil), la frase básica.
    public static func frases(para elemento: MedidaPlan, cuestionario: Cuestionario, idioma: Idioma) -> [String] {
        let frases = elemento.motivos.compactMap { cuestionario.motivo(de: $0)?.valor(en: idioma) }
        return frases.isEmpty ? [cuestionario.motivoBasico.valor(en: idioma)] : frases
    }
}
