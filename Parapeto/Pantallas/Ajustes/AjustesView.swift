import SwiftUI
import Nucleo

/// P8 · Ajustes. La única pantalla con `Form` del sistema.
struct AjustesView: View {
    @Environment(Sesion.self) private var sesion
    @State private var borrando = false
    @State private var salida: Salida?

    /// Páginas públicas del repositorio (`docs/`). Se abren en el navegador, con aviso previo.
    private static let web = "https://brigghouse.github.io/opsec-personal/"
    private var politica: String { Self.web + (sesion.idioma == .es ? "privacidad.html" : "privacy.html") }
    private var soporte: String { Self.web + (sesion.idioma == .es ? "soporte.html" : "soporte.html#en") }

    private func enlaceWeb(_ texto: String, id: String, _ direccion: String) -> some View {
        Button {
            salida = .enlace(direccion)
        } label: {
            Label(texto, systemImage: "arrow.up.right")
                .foregroundStyle(Tema.Tinte.tinta)
        }
        .accessibilityIdentifier(id)
    }

    private var simboloBloqueo: String {
        sesion.biometria == .touchID ? "touchid" : "faceid"
    }

    private var textoBloqueo: String {
        switch sesion.biometria {
        case .faceID: return T("ajustes.bloqueo.faceid")
        case .touchID: return T("ajustes.bloqueo.touchid")
        case .ninguna: return T("ajustes.bloqueo.codigo")
        }
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let corta = info?["CFBundleShortVersionString"] as? String ?? "?"
        let compilacion = info?["CFBundleVersion"] as? String ?? "?"
        return T("ajustes.version.valor", corta, compilacion)
    }

    private func cabecera(_ clave: String) -> some View {
        Text(T(clave))
            .font(Tema.Letra.nota)
            .foregroundStyle(Tema.Tinte.tinta3)
            .textCase(nil)
    }

    private func pie(_ texto: String) -> some View {
        Text(texto)
            .font(Tema.Letra.pie)
            .foregroundStyle(Tema.Tinte.tinta3)
    }

    var body: some View {
        let bloqueo = Binding<Bool>(
            get: { sesion.estado.ajustes.bloqueo },
            set: { nuevo in
                Task { await sesion.fijarBloqueo(nuevo) }
            }
        )
        let recordatorio = Binding<Int>(
            get: { sesion.estado.ajustes.recordatorioDias },
            set: { dias in
                Task { await sesion.fijarRecordatorio(dias: dias) }
            }
        )
        let pais = Binding<Pais>(
            get: { sesion.estado.ajustes.pais },
            set: { sesion.fijarPais($0) }
        )

        Form {
            Section {
                Toggle(isOn: bloqueo) {
                    Label(textoBloqueo, systemImage: simboloBloqueo)
                }
                .tint(Tema.Tinte.lumbre)
                .disabled(!sesion.bloqueoDisponible)
                .accessibilityIdentifier("ajustes.bloqueo")
                if !sesion.bloqueoDisponible, sesion.catalogo?.medida("iphone.codigo") != nil {
                    NavigationLink(value: Ruta.medida("iphone.codigo")) {
                        Text(T("ajustes.bloqueo.sin-codigo"))
                            .foregroundStyle(Tema.Tinte.tinta)
                    }
                    .accessibilityIdentifier("ajustes.bloqueo.codigo")
                }
            } header: {
                cabecera("ajustes.privacidad")
            } footer: {
                pie(T("bloqueo.nota"))
            }
            .listRowBackground(Tema.Tinte.losa)

            Section {
                Picker(selection: recordatorio) {
                    Text(T("ajustes.recordatorio.no")).tag(0)
                    Text(T("ajustes.recordatorio.dias", 30)).tag(30)
                    Text(T("ajustes.recordatorio.dias", 90)).tag(90)
                    Text(T("ajustes.recordatorio.dias", 180)).tag(180)
                } label: {
                    Label(T("ajustes.recordatorio"), systemImage: "bell")
                }
                .accessibilityIdentifier("ajustes.recordatorio")
            } header: {
                cabecera("ajustes.revision")
            } footer: {
                VStack(alignment: .leading, spacing: Tema.Hueco.xxs) {
                    if sesion.perfil?.sigilo == true {
                        pie(T("ajustes.recordatorio.sigilo"))
                    }
                    if sesion.permisoRecordatorioDenegado {
                        pie(T("ajustes.recordatorio.sin-permiso"))
                    }
                }
            }
            .listRowBackground(Tema.Tinte.losa)

            Section {
                Picker(selection: pais) {
                    ForEach(Pais.allCases, id: \.self) { opcion in
                        Text(Nombres.pais(opcion)).tag(opcion)
                    }
                } label: {
                    Label(T("ajustes.pais"), systemImage: "globe")
                }
                .accessibilityIdentifier("ajustes.pais")
                Button {
                    sesion.empezarCuestionario()
                } label: {
                    Label(T("ajustes.rehacer"), systemImage: "arrow.counterclockwise")
                        .foregroundStyle(Tema.Tinte.tinta)
                }
                .accessibilityIdentifier("ajustes.rehacer")
            } header: {
                cabecera("ajustes.tu-plan")
            } footer: {
                pie(T("ajustes.copia"))
            }
            .listRowBackground(Tema.Tinte.losa)

            Section {
                NavigationLink(value: Ruta.limites) {
                    Text(T("ajustes.limites"))
                }
                .accessibilityIdentifier("ajustes.limites")
                NavigationLink(value: Ruta.rastro) {
                    Text(T("ajustes.rastro"))
                }
                .accessibilityIdentifier("ajustes.rastro")
                NavigationLink(value: Ruta.privacidad) {
                    Text(T("ajustes.privacidad"))
                }
                .accessibilityIdentifier("ajustes.privacidad")
                NavigationLink(value: Ruta.fuentes) {
                    Label(T("ajustes.fuentes"), systemImage: "book")
                }
                .accessibilityIdentifier("ajustes.fuentes")
                enlaceWeb(T("ajustes.politica"), id: "ajustes.politica", politica)
                enlaceWeb(T("ajustes.soporte"), id: "ajustes.soporte", soporte)
                LabeledContent(T("ajustes.version")) {
                    Text(version)
                        .font(Tema.Letra.dato)
                        .foregroundStyle(Tema.Tinte.tinta3)
                }
            } header: {
                cabecera("ajustes.acerca")
            }
            .listRowBackground(Tema.Tinte.losa)

            Section {
                BotonBorrar(T("borrado.titulo")) {
                    borrando = true
                }
                .accessibilityIdentifier("ajustes.borrar")
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Tema.Tinte.suelo)
        .foregroundStyle(Tema.Tinte.tinta)
        .navigationTitle(T("pestana.ajustes"))
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $borrando) {
            BorradoView()
        }
        .confirmaSalida($salida) { destino in
            sesion.abrir(destino)
        }
    }
}

/// Página de lectura sencilla: título de barra y párrafos sobre `suelo`.
private struct PaginaLectura<Contenido: View>: View {
    let titulo: String
    private let contenido: Contenido

    init(titulo: String, @ViewBuilder contenido: () -> Contenido) {
        self.titulo = titulo
        self.contenido = contenido()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tema.Hueco.s) {
                contenido
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Tema.Hueco.margen)
            .padding(.vertical, Tema.Hueco.m)
        }
        .background(Tema.Tinte.suelo)
        .navigationTitle(titulo)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct Parrafo: View {
    let texto: String

    var body: some View {
        Text(texto)
            .font(Tema.Letra.cuerpo)
            .lineSpacing(Tema.Letra.interlineadoLectura)
            .foregroundStyle(Tema.Tinte.tinta)
            .sinTruncar()
    }
}

/// Acerca de · Límites de Parapeto: lo mismo que promete la Bienvenida, sin adornos.
struct LimitesView: View {
    var body: some View {
        PaginaLectura(titulo: T("ajustes.limites")) {
            Abrigo(lado: 64)
            ForEach(1...3, id: \.self) { numero in
                Aviso(simbolo: "info.circle", texto: T("bienvenida.2.limite.\(numero)"), volteada: numero % 2 == 0)
            }
            Parrafo(texto: T("limites.pasos"))
            Parrafo(texto: T("limites.bloqueo"))
        }
    }
}

/// Acerca de · Rastro: lo que otra persona puede ver de esta app, dentro y fuera del iPhone.
struct RastroView: View {
    var body: some View {
        PaginaLectura(titulo: T("ajustes.rastro")) {
            ForEach(1...7, id: \.self) { numero in
                Parrafo(texto: T("rastro.\(numero)"))
            }
        }
    }
}

/// Acerca de · Privacidad: lo que la app hace con los datos, comprobable en el código.
struct PrivacidadView: View {
    var body: some View {
        PaginaLectura(titulo: T("ajustes.privacidad")) {
            ForEach(1...6, id: \.self) { numero in
                Parrafo(texto: T("privacidad.\(numero)"))
            }
        }
    }
}

/// Acerca de · Fuentes y licencias: las guías citadas. Solo se enlazan; las notas internas
/// sobre licencias (`fuentes.json`) no se enseñan: están a medio confirmar y solo en español.
struct FuentesView: View {
    @Environment(Sesion.self) private var sesion
    @State private var salida: Salida?

    var body: some View {
        PaginaLectura(titulo: T("ajustes.fuentes")) {
            Parrafo(texto: T("fuentes.nota"))
            if let catalogo = sesion.catalogo {
                VStack(spacing: Tema.Hueco.junta) {
                    ForEach(Array(catalogo.fuentes.enumerated()), id: \.element.id) { indice, fuente in
                        VStack(alignment: .leading, spacing: Tema.Hueco.xxs) {
                            FilaFuente(fuente: fuente, idioma: sesion.idioma, volteada: indice % 2 == 1) {
                                salida = .enlace(fuente.url)
                            }
                            Text(T("fuentes.licencia", fuente.consultada))
                                .font(Tema.Letra.pie)
                                .foregroundStyle(Tema.Tinte.tinta3)
                                .sinTruncar()
                                .padding(.horizontal, Tema.Forma.rellenoPiedra)
                                .padding(.bottom, Tema.Hueco.xs)
                        }
                    }
                }
            }
        }
        .confirmaSalida($salida) { destino in
            sesion.abrir(destino)
        }
    }
}
