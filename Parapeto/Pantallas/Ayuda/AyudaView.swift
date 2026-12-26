import SwiftUI
import Nucleo

/// P7 · Ayuda: emergencias arriba, después el país elegido y lo internacional; los demás
/// países, a un toque. Antes de llamar o de abrir una página se confirma y se dice qué
/// rastro deja.
struct AyudaView: View {
    let comoHoja: Bool

    @Environment(Sesion.self) private var sesion
    @Environment(\.dismiss) private var cerrar
    @State private var salida: Salida?

    var body: some View {
        Group {
            if let catalogo = sesion.catalogo {
                lista(Ayuda.pantalla(recursos: catalogo.recursos, pais: sesion.estado.ajustes.pais))
            } else {
                ErrorCatalogoView()
            }
        }
        .navigationTitle(T("pestana.ayuda"))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if comoHoja {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(T("comun.cerrar"), systemImage: "xmark") {
                        cerrar()
                    }
                    .accessibilityIdentifier("ayuda.cerrar")
                }
            }
        }
        .confirmaSalida($salida) { destino in
            sesion.abrir(destino)
        }
    }

    private func lista(_ pantalla: PantallaAyuda) -> some View {
        let pais = sesion.estado.ajustes.pais.rawValue
        let cercanos = pantalla.grupos.filter { $0.ambito.rawValue == pais || $0.ambito == .int }
        let otros = pantalla.grupos.filter { grupo in !cercanos.contains { $0.ambito == grupo.ambito } }

        return List {
            if let emergencia = pantalla.emergencia, let telefono = emergencia.telefono {
                Section {
                    Button(T("ayuda.llamar", telefono), systemImage: "phone.fill") {
                        salida = .llamada(telefono)
                    }
                    .font(.headline)
                    .accessibilityIdentifier("ayuda.emergencia")
                } header: {
                    Text(T("ayuda.peligro"))
                }
                .headerProminence(.increased)
            }
            ForEach(cercanos) { grupo in
                SeccionesRecursos(grupo: grupo, conTitulo: true) { salida = $0 }
            }
            if !otros.isEmpty {
                Section {
                    ForEach(otros) { grupo in
                        NavigationLink(Nombres.ambito(grupo.ambito), value: Ruta.ayuda(grupo.ambito))
                            .accessibilityIdentifier("ayuda.ambito.\(grupo.ambito.rawValue)")
                    }
                } header: {
                    Text(T("ayuda.otros-paises"))
                }
                .headerProminence(.increased)
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
    }
}

/// Los recursos de otro país.
struct AyudaAmbitoView: View {
    let ambito: AmbitoRecurso

    @Environment(Sesion.self) private var sesion
    @State private var salida: Salida?

    var body: some View {
        let recursos = (sesion.catalogo?.recursos ?? [])
            .filter { $0.pais == ambito }
            .sorted { $0.orden < $1.orden }
        List {
            SeccionesRecursos(grupo: GrupoAyuda(ambito: ambito, recursos: recursos), conTitulo: false) { salida = $0 }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
        .navigationTitle(Nombres.ambito(ambito))
        .navigationBarTitleDisplayMode(.inline)
        .confirmaSalida($salida) { destino in
            sesion.abrir(destino)
        }
    }
}

/// Cada recurso en su bloque: quién es, cuándo atiende y sus dos salidas. Sin fecha de
/// verificación solo ofrece la web (sección 9 del plan).
private struct SeccionesRecursos: View {
    let grupo: GrupoAyuda
    let conTitulo: Bool
    let alSalir: (Salida) -> Void

    @Environment(Sesion.self) private var sesion

    var body: some View {
        ForEach(Array(grupo.recursos.enumerated()), id: \.element.id) { indice, recurso in
            Section {
                datos(recurso)
                if let telefono = recurso.telefonoVisible {
                    Button(T("ayuda.llamar", Nombres.telefono(telefono)), systemImage: "phone") {
                        alSalir(.llamada(telefono))
                    }
                    .accessibilityIdentifier("ayuda.llamar.\(recurso.id)")
                }
                if let web = recurso.web {
                    Button(T("ayuda.abrir-web"), systemImage: "safari") {
                        alSalir(.enlace(web))
                    }
                    .accessibilityIdentifier("ayuda.web.\(recurso.id)")
                }
            } header: {
                if conTitulo, indice == 0 {
                    Text(Nombres.ambito(grupo.ambito))
                        .accessibilityIdentifier("ayuda.grupo.\(grupo.ambito.rawValue)")
                }
            }
            .headerProminence(.increased)
        }
    }

    private func datos(_ recurso: Recurso) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(sesion.texto(recurso.nombre))
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("ayuda.recurso.\(recurso.id)")
            Text(sesion.texto(recurso.para))
                .font(.subheadline)
            Group {
                if let horario = recurso.horarioVisible {
                    Text(sesion.texto(horario))
                }
                if recurso.verificado != nil, let correo = recurso.correo {
                    Text(T("ayuda.correo", correo))
                        .textSelection(.enabled)
                }
                if recurso.telefonoVisible != nil, let nota = recurso.nota {
                    Text(sesion.texto(nota))
                        .foregroundStyle(Color.primary)
                }
                if recurso.verificado == nil, !recurso.emergencia {
                    Text(T("ayuda.sin-verificar"))
                }
            }
            .font(.footnote)
            .foregroundStyle(Color.texto2)
        }
        .padding(.vertical, 2)
    }
}
