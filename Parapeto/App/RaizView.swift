import SwiftUI
import Nucleo

/// Destinos de navegación compartidos por las cuatro pestañas.
enum Ruta: Hashable {
    case medida(String)
    case modo(String)
    case perfil
    case limites
    case rastro
    case privacidad
    case fuentes
}

extension View {
    func destinosParapeto() -> some View {
        navigationDestination(for: Ruta.self) { ruta in
            switch ruta {
            case .medida(let id): MedidaView(idMedida: id)
            case .modo(let id): ModoDetalleView(idModo: id)
            case .perfil: PerfilView(enFlujo: false)
            case .limites: LimitesView()
            case .rastro: RastroView()
            case .privacidad: PrivacidadView()
            case .fuentes: FuentesView()
            }
        }
    }
}

/// Decide qué se ve: error de datos, bloqueo, bienvenida, cuestionario o las pestañas.
/// Mientras la app está bloqueada, nada del contenido existe en el árbol de vistas.
struct RaizView: View {
    @Environment(Sesion.self) private var sesion
    @Environment(\.scenePhase) private var fase
    @State private var cubierta = VentanaCubierta()

    var body: some View {
        contenido
            .background(Tema.Tinte.suelo)
            .onChange(of: fase) { _, nueva in
                switch nueva {
                case .active:
                    cubierta.ocultar()
                    Task { await sesion.alVolverActiva() }
                case .background:
                    cubierta.mostrar()
                    sesion.alPasarASegundoPlano()
                default:
                    cubierta.mostrar()
                }
            }
            .task {
                await sesion.alVolverActiva()
            }
    }

    @ViewBuilder
    private var contenido: some View {
        if let problema = sesion.problemaDatos {
            ErrorDatosView(problema: problema)
        } else if sesion.bloqueada {
            BloqueoView()
        } else if sesion.catalogo == nil {
            ErrorCatalogoView()
        } else if !sesion.estado.ajustes.bienvenidaVista {
            BienvenidaView()
        } else if let flujo = sesion.flujo {
            switch flujo {
            case .cuestionario:
                CuestionarioView()
            case .perfil:
                NavigationStack {
                    PerfilView(enFlujo: true)
                }
            }
        } else {
            PestanasView()
        }
    }
}

/// Las cuatro pestañas tras la bienvenida.
struct PestanasView: View {
    @State private var pestana = 0

    var body: some View {
        TabView(selection: $pestana) {
            NavigationStack {
                PlanView()
                    .destinosParapeto()
            }
            .tabItem { Label(T("pestana.plan"), systemImage: "rectangle.stack") }
            .tag(0)

            NavigationStack {
                ModosView()
                    .destinosParapeto()
            }
            .tabItem { Label(T("pestana.modos"), systemImage: "signpost.right") }
            .tag(1)

            NavigationStack {
                AyudaView(comoHoja: false)
                    .destinosParapeto()
            }
            .tabItem { Label(T("pestana.ayuda"), systemImage: "lifepreserver") }
            .tag(2)

            NavigationStack {
                AjustesView()
                    .destinosParapeto()
            }
            .tabItem { Label(T("pestana.ajustes"), systemImage: "gearshape") }
            .tag(3)
        }
        .tint(Tema.Tinte.lumbre)
    }
}

/// El catálogo no se pudo cargar. No debería pasar: va empaquetado con la app.
struct ErrorCatalogoView: View {
    @Environment(Sesion.self) private var sesion

    var body: some View {
        VStack(alignment: .leading, spacing: Tema.Hueco.m) {
            Aviso(simbolo: "exclamationmark.circle", texto: T("error.catalogo"), clase: .error)
            BotonSecundario(T("comun.reintentar")) {
                sesion.reintentarCatalogo()
            }
            .accessibilityIdentifier("error.reintentar")
        }
        .padding(Tema.Hueco.margen)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .background(Tema.Tinte.suelo)
    }
}
