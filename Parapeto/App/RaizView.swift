import SwiftUI
import Nucleo

/// Las cuatro pestañas.
enum Pestana: Hashable {
    case plan
    case situaciones
    case ayuda
    case ajustes
}

/// Destinos de navegación compartidos por las cuatro pestañas.
enum Ruta: Hashable {
    case medida(String)
    case tareas(Tramo, Area?)
    case modo(String)
    case perfil
    case ayuda(AmbitoRecurso)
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
            case .tareas(let tramo, let area): TareasView(tramo: tramo, area: area)
            case .modo(let id): ModoDetalleView(idModo: id)
            case .perfil: PerfilView(enFlujo: false)
            case .ayuda(let ambito): AyudaAmbitoView(ambito: ambito)
            case .limites: LimitesView()
            case .rastro: RastroView()
            case .privacidad: PrivacidadView()
            case .fuentes: FuentesView()
            }
        }
    }
}

/// «Ayuda» como hoja, con su propia navegación.
struct HojaAyuda: View {
    var body: some View {
        NavigationStack {
            AyudaView(comoHoja: true)
                .destinosParapeto()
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
    @Environment(Sesion.self) private var sesion

    private func camino(_ pestana: Pestana) -> Binding<[Ruta]> {
        Binding(
            get: { sesion.caminos[pestana] ?? [] },
            set: { sesion.caminos[pestana] = $0 }
        )
    }

    private func pila<Raiz: View>(_ pestana: Pestana, @ViewBuilder raiz: () -> Raiz) -> some View {
        NavigationStack(path: camino(pestana)) {
            raiz().destinosParapeto()
        }
        .tag(pestana)
    }

    var body: some View {
        @Bindable var sesion = sesion
        TabView(selection: $sesion.pestana) {
            pila(.plan) { PlanView() }
                .tabItem { Label(T("pestana.plan"), systemImage: "checklist") }
            pila(.situaciones) { ModosView() }
                .tabItem { Label(T("pestana.modos"), systemImage: "signpost.right") }
            pila(.ayuda) { AyudaView(comoHoja: false) }
                .tabItem { Label(T("pestana.ayuda"), systemImage: "phone") }
            pila(.ajustes) { AjustesView() }
                .tabItem { Label(T("pestana.ajustes"), systemImage: "gearshape") }
        }
        .sensoryFeedback(.success, trigger: sesion.completadas)
    }
}

/// El catálogo no se pudo cargar. No debería pasar: va empaquetado con la app.
struct ErrorCatalogoView: View {
    @Environment(Sesion.self) private var sesion

    var body: some View {
        ContentUnavailableView {
            Label(T("error.catalogo"), systemImage: "exclamationmark.triangle")
        } actions: {
            Button {
                sesion.reintentarCatalogo()
            } label: {
                RotuloEnlace(T("comun.reintentar"))
            }
            .accessibilityIdentifier("error.reintentar")
        }
    }
}
