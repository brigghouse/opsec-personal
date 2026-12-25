import Foundation

/// Errores tipados de la carga del contenido. Se detectan en las pruebas, nunca en silencio.
public enum ErrorCatalogo: Error, Equatable, Sendable {
    /// El fichero no está en el paquete.
    case faltaRecurso(String)
    /// El fichero no es JSON válido o no tiene la forma esperada.
    case jsonInvalido(fichero: String, detalle: String)
    /// El JSON se lee, pero el contenido es incoherente (ids repetidos, referencias rotas…).
    case contenido([String])
}

/// Todo el contenido de la app: los cinco JSON de `Recursos/`, ya validados.
public struct Catalogo: Sendable, Equatable {
    public static let ficheros = ["cuestionario", "medidas", "modos", "fuentes", "recursos"]

    public let cuestionario: Cuestionario
    /// Versión de iOS para la que se redactaron los pasos de las medidas.
    public let versionIOSPasos: String
    public let medidas: [Medida]
    public let modos: [Modo]
    public let fuentes: [Fuente]
    public let recursos: [Recurso]

    /// Crea un catálogo y comprueba su coherencia.
    public init(
        cuestionario: Cuestionario,
        versionIOSPasos: String,
        medidas: [Medida],
        modos: [Modo],
        fuentes: [Fuente],
        recursos: [Recurso]
    ) throws {
        self.cuestionario = cuestionario
        self.versionIOSPasos = versionIOSPasos
        self.medidas = medidas
        self.modos = modos
        self.fuentes = fuentes
        self.recursos = recursos
        let problemas = Catalogo.problemas(
            cuestionario: cuestionario,
            versionIOSPasos: versionIOSPasos,
            medidas: medidas,
            modos: modos,
            fuentes: fuentes,
            recursos: recursos
        )
        if !problemas.isEmpty {
            throw ErrorCatalogo.contenido(problemas)
        }
    }

    /// Carga el contenido empaquetado con `Nucleo`.
    public static func cargar() throws -> Catalogo {
        try cargar(desde: Bundle.module)
    }

    /// Carga los cinco JSON de un bundle.
    public static func cargar(desde bundle: Bundle) throws -> Catalogo {
        var datos: [String: Data] = [:]
        for nombre in ficheros {
            guard let url = bundle.url(forResource: nombre, withExtension: "json") else {
                throw ErrorCatalogo.faltaRecurso("\(nombre).json")
            }
            do {
                datos[nombre] = try Data(contentsOf: url)
            } catch {
                throw ErrorCatalogo.faltaRecurso("\(nombre).json")
            }
        }
        return try decodificar(
            cuestionario: datos["cuestionario"] ?? Data(),
            medidas: datos["medidas"] ?? Data(),
            modos: datos["modos"] ?? Data(),
            fuentes: datos["fuentes"] ?? Data(),
            recursos: datos["recursos"] ?? Data()
        )
    }

    /// Decodifica y valida el contenido a partir de los datos de cada fichero.
    public static func decodificar(
        cuestionario: Data,
        medidas: Data,
        modos: Data,
        fuentes: Data,
        recursos: Data
    ) throws -> Catalogo {
        let ficheroMedidas = try leer(FicheroMedidas.self, de: medidas, fichero: "medidas.json")
        return try Catalogo(
            cuestionario: try leer(Cuestionario.self, de: cuestionario, fichero: "cuestionario.json"),
            versionIOSPasos: ficheroMedidas.versionIOSPasos,
            medidas: ficheroMedidas.medidas,
            modos: try leer([Modo].self, de: modos, fichero: "modos.json"),
            fuentes: try leer([Fuente].self, de: fuentes, fichero: "fuentes.json"),
            recursos: try leer([Recurso].self, de: recursos, fichero: "recursos.json")
        )
    }

    static func leer<T: Decodable>(_ tipo: T.Type, de datos: Data, fichero: String) throws -> T {
        do {
            return try JSONDecoder().decode(tipo, from: datos)
        } catch let error as DecodingError {
            throw ErrorCatalogo.jsonInvalido(fichero: fichero, detalle: describir(error))
        } catch {
            throw ErrorCatalogo.jsonInvalido(fichero: fichero, detalle: String(describing: error))
        }
    }

    private static func describir(_ error: DecodingError) -> String {
        func ruta(_ contexto: DecodingError.Context) -> String {
            let camino = contexto.codingPath.map { clave in
                clave.intValue.map { "[\($0)]" } ?? clave.stringValue
            }.joined(separator: ".")
            return camino.isEmpty ? contexto.debugDescription : "\(camino): \(contexto.debugDescription)"
        }
        switch error {
        case .dataCorrupted(let contexto):
            return ruta(contexto)
        case .keyNotFound(let clave, let contexto):
            return "falta «\(clave.stringValue)» · \(ruta(contexto))"
        case .typeMismatch(_, let contexto):
            return "tipo incorrecto · \(ruta(contexto))"
        case .valueNotFound(_, let contexto):
            return "valor ausente · \(ruta(contexto))"
        @unknown default:
            return String(describing: error)
        }
    }

    // MARK: Consultas

    public func medida(_ id: String) -> Medida? {
        medidas.first { $0.id == id }
    }

    public func modo(_ id: String) -> Modo? {
        modos.first { $0.id == id }
    }

    public func fuente(_ id: String) -> Fuente? {
        fuentes.first { $0.id == id }
    }

    /// Recursos de ayuda en el orden de la pantalla: emergencias arriba, después el país
    /// elegido, después el resto; dentro de cada grupo, por `orden` y por `id`.
    public func recursosOrdenados(para pais: Pais) -> [Recurso] {
        func grupo(_ recurso: Recurso) -> Int {
            let esDelPais = recurso.pais.rawValue == pais.rawValue
            if recurso.emergencia { return esDelPais ? 0 : 1 }
            return esDelPais ? 2 : 3
        }
        return recursos.sorted { a, b in
            let ga = grupo(a)
            let gb = grupo(b)
            if ga != gb { return ga < gb }
            if a.pais != b.pais { return a.pais.rawValue < b.pais.rawValue }
            if a.orden != b.orden { return a.orden < b.orden }
            return a.id < b.id
        }
    }

    // MARK: Coherencia

    /// Comprobaciones que el decodificador no hace por sí solo. El validador de Python
    /// (`herramientas/validar_contenido.py`) repite estas y añade las editoriales.
    static func problemas(
        cuestionario: Cuestionario,
        versionIOSPasos: String,
        medidas: [Medida],
        modos: [Modo],
        fuentes: [Fuente],
        recursos: [Recurso]
    ) -> [String] {
        var problemas: [String] = []

        func repetidos(_ ids: [String], en lugar: String) {
            var vistos: Set<String> = []
            for id in ids where !vistos.insert(id).inserted {
                problemas.append("\(lugar): id repetido «\(id)»")
            }
        }

        if VersionIOS(versionIOSPasos) == nil {
            problemas.append("medidas.json: versionIOSPasos «\(versionIOSPasos)» no es una versión")
        }

        // Cuestionario.
        repetidos(cuestionario.preguntas.map(\.id), en: "cuestionario.json")
        for pregunta in cuestionario.preguntas {
            repetidos(pregunta.opciones.map(\.id), en: "cuestionario.json, pregunta «\(pregunta.id)»")
            for id in pregunta.porDefecto where pregunta.opcion(id) == nil {
                problemas.append("cuestionario.json, pregunta «\(pregunta.id)»: porDefecto «\(id)» no existe")
            }
        }
        repetidos(cuestionario.usa.map(\.id), en: "cuestionario.json, usa")
        for nivel in 1...4 where cuestionario.nombre(delNivel: nivel) == nil {
            problemas.append("cuestionario.json: falta el nombre del nivel \(nivel)")
        }
        let senales = cuestionario.senalesConocidas
        for pregunta in cuestionario.preguntas {
            if let soloSi = pregunta.soloSi, !senales.contains(soloSi) {
                problemas.append("cuestionario.json, pregunta «\(pregunta.id)»: soloSi «\(soloSi)» no existe")
            }
        }

        // Fuentes.
        repetidos(fuentes.map(\.id), en: "fuentes.json")
        let idsFuentes = Set(fuentes.map(\.id))
        for fuente in fuentes where !fuente.url.hasPrefix("https://") {
            problemas.append("fuentes.json, «\(fuente.id)»: la dirección no es https")
        }

        // Medidas.
        repetidos(medidas.map(\.id), en: "medidas.json")
        let idsMedidas = Set(medidas.map(\.id))
        for medida in medidas {
            let lugar = "medidas.json, «\(medida.id)»"
            if !(1...3).contains(medida.coste) { problemas.append("\(lugar): coste fuera de 1 a 3") }
            if !(1...3).contains(medida.impacto) { problemas.append("\(lugar): impacto fuera de 1 a 3") }
            if !(1...4).contains(medida.nivelMin) { problemas.append("\(lugar): nivelMin fuera de 1 a 4") }
            if medida.minutos < 1 { problemas.append("\(lugar): minutos menor que 1") }
            if medida.pasos.isEmpty { problemas.append("\(lugar): sin pasos") }
            if let iosMin = medida.iosMin, VersionIOS(iosMin) == nil {
                problemas.append("\(lugar): iosMin «\(iosMin)» no es una versión")
            }
            if let dias = medida.revisarCadaDias, dias < 1 {
                problemas.append("\(lugar): revisarCadaDias menor que 1")
            }
            if medida.fuentes.isEmpty { problemas.append("\(lugar): sin fuentes") }
            for fuente in medida.fuentes where !idsFuentes.contains(fuente) {
                problemas.append("\(lugar): fuente desconocida «\(fuente)»")
            }
            for senal in medida.cuando.senales.sorted() where !senales.contains(senal) {
                problemas.append("\(lugar): señal desconocida «\(senal)» en cuando")
            }
            for senal in medida.pesos.keys.sorted() where !senales.contains(senal) {
                problemas.append("\(lugar): señal desconocida «\(senal)» en pesos")
            }
        }

        // Modos.
        repetidos(modos.map(\.id), en: "modos.json")
        var idsPropios: [String] = []
        for modo in modos {
            let lugar = "modos.json, «\(modo.id)»"
            if modo.fases.isEmpty { problemas.append("\(lugar): sin fases") }
            repetidos(modo.fases.map(\.id), en: lugar)
            for fase in modo.fases {
                if fase.elementos.isEmpty { problemas.append("\(lugar), fase «\(fase.id)»: vacía") }
                for elemento in fase.elementos {
                    switch elemento {
                    case .medida(let id):
                        if !idsMedidas.contains(id) {
                            problemas.append("\(lugar): medida desconocida «\(id)»")
                        }
                    case .propio(let propio):
                        idsPropios.append(propio.id)
                        if !propio.id.hasPrefix(modo.id + ".") {
                            problemas.append("\(lugar): el propio «\(propio.id)» no empieza por «\(modo.id).»")
                        }
                        if propio.fuentes.isEmpty {
                            problemas.append("\(lugar): el propio «\(propio.id)» no tiene fuentes")
                        }
                        for fuente in propio.fuentes where !idsFuentes.contains(fuente) {
                            problemas.append("\(lugar): fuente desconocida «\(fuente)» en «\(propio.id)»")
                        }
                    }
                }
            }
        }
        repetidos(idsPropios, en: "modos.json, propios")

        // Recursos.
        repetidos(recursos.map(\.id), en: "recursos.json")
        for recurso in recursos {
            let lugar = "recursos.json, «\(recurso.id)»"
            if let telefono = recurso.telefono, telefono.isEmpty || !telefono.allSatisfy(\.isNumber) {
                problemas.append("\(lugar): el teléfono lleva solo dígitos")
            }
            if let web = recurso.web, !web.hasPrefix("https://") {
                problemas.append("\(lugar): la web no es https")
            }
            if recurso.telefono == nil && recurso.web == nil {
                problemas.append("\(lugar): sin teléfono ni web")
            }
        }

        return problemas
    }
}
