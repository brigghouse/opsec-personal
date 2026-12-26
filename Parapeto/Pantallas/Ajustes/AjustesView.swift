import SwiftUI
import Nucleo

/// P8 · Ajustes.
struct AjustesView: View {
    @Environment(Sesion.self) private var sesion
    @State private var borrando = false
    @State private var salida: Salida?

    /// Páginas públicas del repositorio (`docs/`). Se abren en el navegador, con aviso previo.
    private static let web = "https://brigghouse.github.io/parapeto/"
    private var politica: String { Self.web + (sesion.idioma == .es ? "privacidad.html" : "privacy.html") }
    private var soporte: String { Self.web + (sesion.idioma == .es ? "soporte.html" : "soporte.html#en") }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let corta = info?["CFBundleShortVersionString"] as? String ?? "?"
        let compilacion = info?["CFBundleVersion"] as? String ?? "?"
        return T("ajustes.version.valor", corta, compilacion)
    }

    var body: some View {
        Form {
            privacidad
            recordatorio
            plan
            acerca
            Section {
                Button(T("borrado.titulo"), role: .destructive) {
                    borrando = true
                }
                .accessibilityIdentifier("ajustes.borrar")
            }
        }
        .navigationTitle(T("pestana.ajustes"))
        .navigationBarTitleDisplayMode(.large)
        .confirmaBorrado($borrando)
        .confirmaSalida($salida) { destino in
            sesion.abrir(destino)
        }
    }

    private var privacidad: some View {
        Section {
            InterruptorBloqueo()
                .accessibilityIdentifier("ajustes.bloqueo")
            if !sesion.bloqueoDisponible, sesion.catalogo?.medida("iphone.codigo") != nil {
                NavigationLink(T("ajustes.bloqueo.sin-codigo"), value: Ruta.medida("iphone.codigo"))
                    .accessibilityIdentifier("ajustes.bloqueo.codigo")
            }
        } footer: {
            Text(T("bloqueo.nota"))
        }
    }

    private var recordatorio: some View {
        let dias = Binding<Int>(
            get: { sesion.estado.ajustes.recordatorioDias },
            set: { nuevo in
                Task { await sesion.fijarRecordatorio(dias: nuevo) }
            }
        )
        return Section {
            Picker(T("ajustes.recordatorio"), selection: dias) {
                Text(T("ajustes.recordatorio.no")).tag(0)
                Text(T("ajustes.recordatorio.dias", 30)).tag(30)
                Text(T("ajustes.recordatorio.dias", 90)).tag(90)
                Text(T("ajustes.recordatorio.dias", 180)).tag(180)
            }
            .accessibilityIdentifier("ajustes.recordatorio")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                if sesion.perfil?.sigilo == true {
                    Text(T("ajustes.recordatorio.sigilo"))
                }
                if sesion.permisoRecordatorioDenegado {
                    Text(T("ajustes.recordatorio.sin-permiso"))
                }
            }
        }
    }

    private var plan: some View {
        let pais = Binding<Pais>(
            get: { sesion.estado.ajustes.pais },
            set: { sesion.fijarPais($0) }
        )
        return Section {
            Picker(T("ajustes.pais"), selection: pais) {
                ForEach(Pais.allCases, id: \.self) { opcion in
                    Text(Nombres.pais(opcion)).tag(opcion)
                }
            }
            .accessibilityIdentifier("ajustes.pais")
            Button(T("ajustes.rehacer")) {
                sesion.empezarCuestionario()
            }
            .accessibilityIdentifier("ajustes.rehacer")
        } footer: {
            Text(T("ajustes.copia"))
        }
    }

    private var acerca: some View {
        Section {
            NavigationLink(T("ajustes.limites"), value: Ruta.limites)
                .accessibilityIdentifier("ajustes.limites")
            NavigationLink(T("ajustes.rastro"), value: Ruta.rastro)
                .accessibilityIdentifier("ajustes.rastro")
            NavigationLink(T("ajustes.privacidad"), value: Ruta.privacidad)
                .accessibilityIdentifier("ajustes.privacidad")
            NavigationLink(T("ajustes.fuentes"), value: Ruta.fuentes)
                .accessibilityIdentifier("ajustes.fuentes")
            Button(T("ajustes.politica")) {
                salida = .enlace(politica)
            }
            .accessibilityIdentifier("ajustes.politica")
            Button(T("ajustes.soporte")) {
                salida = .enlace(soporte)
            }
            .accessibilityIdentifier("ajustes.soporte")
            LabeledContent(T("ajustes.version"), value: version)
        }
    }
}

/// Página de lectura: un párrafo por fila.
private struct PaginaLectura: View {
    let titulo: String
    let parrafos: [String]

    var body: some View {
        List(parrafos, id: \.self) { parrafo in
            Text(parrafo)
                .padding(.vertical, 4)
        }
        .listStyle(.insetGrouped)
        .navigationTitle(titulo)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Acerca de · Límites de Parapeto: lo mismo que dice la Bienvenida, y algo más.
struct LimitesView: View {
    var body: some View {
        PaginaLectura(
            titulo: T("ajustes.limites"),
            parrafos: (1...3).map { T("bienvenida.2.limite.\($0)") } + [T("limites.pasos"), T("limites.bloqueo")]
        )
    }
}

/// Acerca de · Rastro: lo que otra persona puede ver de esta app, dentro y fuera del iPhone.
struct RastroView: View {
    var body: some View {
        PaginaLectura(titulo: T("ajustes.rastro"), parrafos: (1...7).map { T("rastro.\($0)") })
    }
}

/// Acerca de · Privacidad: lo que la app hace con los datos, comprobable en el código.
struct PrivacidadView: View {
    var body: some View {
        PaginaLectura(titulo: T("ajustes.privacidad"), parrafos: (1...6).map { T("privacidad.\($0)") })
    }
}

/// Acerca de · Fuentes y licencias: las guías citadas y el origen del icono. Las notas internas
/// sobre licencias (`fuentes.json`) no se enseñan: están a medio confirmar y solo en español.
struct FuentesView: View {
    @Environment(Sesion.self) private var sesion
    @State private var salida: Salida?

    var body: some View {
        List {
            Section {
                ForEach(sesion.catalogo?.fuentes ?? []) { fuente in
                    FilaFuente(fuente: fuente, idioma: sesion.idioma, consultada: true) {
                        salida = .enlace(fuente.url)
                    }
                }
            } footer: {
                Text(T("fuentes.nota"))
            }
            Section {
                Text(T("fuentes.icono"))
                    .font(.subheadline)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(T("ajustes.fuentes"))
        .navigationBarTitleDisplayMode(.inline)
        .confirmaSalida($salida) { destino in
            sesion.abrir(destino)
        }
    }
}
