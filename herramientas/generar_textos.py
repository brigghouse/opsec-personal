#!/usr/bin/env python3
"""Textos de la interfaz de Parapeto (es / en).

Escribe Parapeto/Recursos/Localizable.xcstrings a partir de la tabla TEXTOS y comprueba:
- que toda clave usada en el código con T("…") existe (también las que se forman con un
  valor: área, tramo, nivel…);
- que ningún texto lleva una palabra prohibida (sección 4 del plan) ni mayúsculas sostenidas;
- que los huecos (%lld, %@) coinciden en español y en inglés.

Uso: python3 herramientas/generar_textos.py [--comprobar]
Con --comprobar no escribe: falla si el fichero guardado no coincide con la tabla.
"""
import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
DESTINO = RAIZ / "Parapeto" / "Recursos" / "Localizable.xcstrings"
CODIGO = RAIZ / "Parapeto"

# clave: (español, inglés británico)
TEXTOS = {
    # Pestañas y comunes (DISENO 12)
    "pestana.plan": ("Plan", "Plan"),
    "pestana.modos": ("Modos", "Situations"),
    "pestana.ayuda": ("Ayuda", "Help"),
    "pestana.ajustes": ("Ajustes", "Settings"),
    "comun.cancelar": ("Cancelar", "Cancel"),
    "comun.cerrar": ("Cerrar", "Close"),
    "comun.atras": ("Atrás", "Back"),
    "comun.saltar": ("Saltar", "Skip"),
    "comun.siguiente": ("Siguiente", "Next"),
    "comun.reintentar": ("Reintentar", "Try again"),
    "area.todas": ("Todas", "All"),
    "area.iphone": ("iPhone", "iPhone"),
    "area.cuentas": ("Cuentas", "Accounts"),
    "area.comunicaciones": ("Comunicaciones", "Messaging"),
    "area.redes": ("Redes", "Social media"),
    "area.viajes": ("Viajes", "Travel"),
    "area.huella": ("Huella pública", "Public footprint"),
    "ambito.es": ("España", "Spain"),
    "ambito.gb": ("Reino Unido", "United Kingdom"),
    "ambito.int": ("Internacional", "International"),
    "pais.es": ("España", "Spain"),
    "pais.gb": ("Reino Unido", "United Kingdom"),
    "pais.otro": ("Otro", "Other"),
    "coste.1": ("Cuesta poco", "Low effort"),
    "coste.2": ("Cambia un hábito", "Changes a habit"),
    "coste.3": ("Molesta de verdad", "A real nuisance"),
    "coste.1.a11y": ("Coste bajo", "Low cost"),
    "coste.2.a11y": ("Coste medio", "Medium cost"),
    "coste.3.a11y": ("Coste alto", "High cost"),
    "nivel.1": ("Nivel básico", "Basic level"),
    "nivel.2": ("Nivel reforzado", "Strengthened level"),
    "nivel.3": ("Nivel alto", "High level"),
    "nivel.4": ("Nivel crítico", "Critical level"),
    "tramo.empieza": ("Empieza por aquí", "Start here"),
    "tramo.despues": ("Después", "Next"),
    "tramo.conCuidado": ("Con cuidado", "With care"),
    "tramo.tocaRevisar": ("Toca revisar", "Due for review"),
    "tramo.masAdelante": ("Más adelante", "Later"),
    "tramo.hechas": ("Hechas", "Done"),
    "tramo.descartadas": ("Descartadas", "Not for me"),
    "tramo.recuento.a11y": ("%lld medidas", "%lld measures"),
    "tramo.abierto.a11y": ("Abierto", "Expanded"),
    "tramo.plegado.a11y": ("Plegado", "Collapsed"),
    "estado.hecha": ("Hecha", "Done"),
    "estado.pendiente": ("Pendiente", "To do"),
    "estado.noAplica": ("No me aplica", "Not for me"),
    "estado.pospuesta": ("Pospuesta", "Postponed"),
    "estado.detectada": ("Detectado", "Detected"),
    "estado.detectada.a11y": ("Detectada en este iPhone", "Detected on this iPhone"),
    "exclusion.ios": ("Requiere iOS %@", "Needs iOS %@"),
    "exclusion.coste": ("Supera el esfuerzo que elegiste", "More effort than you chose"),
    "exclusion.pospuesta": ("Pospuesta hasta el %@", "Postponed until %@"),
    "aviso.conCuidado": (
        "La otra persona puede notar estos cambios. Hazlos cuando sea seguro para ti, mejor con apoyo.",
        "The other person may notice these changes. Make them when it is safe for you, ideally with support.",
    ),
    "aviso.ruptura": (
        "Si esa persona puede ver este teléfono, quizá vea también esta app. Si crees que corres peligro, "
        "habla antes con un servicio especializado: te ayudan a hacer un plan. Cortar accesos de golpe "
        "puede notarse; elige tú el momento.",
        "If that person can see this phone, they may see this app too. If you think you are in danger, "
        "talk to a specialist service first: they help you make a plan. Cutting off access all at once "
        "can be noticed; you choose the moment.",
    ),
    "error.catalogo": ("No se ha podido cargar el contenido.", "The content could not be loaded."),

    # P1 · Bienvenida
    "bienvenida.1.titulo": ("Un plan a tu medida", "A plan that fits you"),
    "bienvenida.1.texto": (
        "Unas pocas preguntas sobre lo que quieres proteger y de quién. Con eso, Parapeto ordena lo que puedes hacer hoy en tu iPhone y lo que puede esperar.",
        "A few questions about what you want to protect, and from whom. From those, Parapeto sorts what you can do on your iPhone today and what can wait.",
    ),
    "bienvenida.2.titulo": ("Lo que no hace", "What it does not do"),
    "bienvenida.2.limite.1": (
        "No analiza tu teléfono ni detecta programas espía.",
        "It does not scan your phone or detect spyware.",
    ),
    "bienvenida.2.limite.2": (
        "No sustituye a una persona especialista ni a un servicio de ayuda.",
        "It does not replace a specialist or a support service.",
    ),
    "bienvenida.2.limite.3": (
        "No promete que nadie pueda encontrarte: reduce riesgos, no los elimina.",
        "It does not promise that nobody can find you: it reduces risks, it does not remove them.",
    ),
    "bienvenida.3.titulo": ("Se queda en este iPhone", "It stays on this iPhone"),
    "bienvenida.3.linea.1": ("Sin cuenta y sin conexión.", "No account and no connection."),
    "bienvenida.3.linea.2": (
        "Tus respuestas no salen del teléfono ni entran en la copia de seguridad.",
        "Your answers never leave the phone or go into its backup.",
    ),
    "bienvenida.3.linea.3": ("Puedes borrarlo todo en dos segundos.", "You can erase everything in two seconds."),
    "bienvenida.3.rastro": (
        "La app no pasa inadvertida: queda en tu historial de compras y, si compartes compras con En "
        "Familia, el grupo puede verla. Si alguien controla tu teléfono, quizá sea mejor usar otro.",
        "The app does not go unnoticed: it stays in your purchase history and, if you share purchases "
        "with Family Sharing, the group can see it. If someone controls your phone, it may be better to "
        "use another one.",
    ),
    "bienvenida.empezar": ("Empezar", "Start"),
    "bienvenida.ayuda": ("Necesito ayuda ahora", "I need help now"),
    "bienvenida.borrado": ("Se ha borrado todo.", "Everything has been erased."),
    "bienvenida.pagina.a11y": ("Página %1$lld de %2$lld", "Page %1$lld of %2$lld"),

    # P2 · Cuestionario
    "cuestionario.elige.una": ("Elige una", "Choose one"),
    "cuestionario.elige.hasta-cuatro": ("Elige hasta cuatro", "Choose up to four"),
    "cuestionario.elige.hasta": ("Elige hasta %lld", "Choose up to %lld"),
    "cuestionario.elige.varias": ("Elige las que quieras", "Choose any that apply"),
    "cuestionario.minimo": ("Elige al menos una.", "Choose at least one."),
    "cuestionario.ver-perfil": ("Ver mi perfil", "See my profile"),
    "cuestionario.uso.titulo": ("¿Qué usas?", "What do you use?"),
    "cuestionario.uso.texto": (
        "Solo sirve para no proponerte pasos de apps que no tienes.",
        "Only used to avoid suggesting steps for apps you do not have.",
    ),
    "cuestionario.progreso.a11y": ("Pregunta %1$lld de %2$lld", "Question %1$lld of %2$lld"),
    "cuestionario.unica.a11y": ("Respuesta única", "Single answer"),
    "cuestionario.varias.a11y": ("Varias respuestas", "Multiple answers"),
    "cuestionario.maximo.a11y": ("Máximo alcanzado", "Maximum reached"),

    # P3 · Perfil
    "perfil.titulo": ("Tu perfil", "Your profile"),
    "perfil.esfuerzo": ("Esfuerzo que aceptas", "Effort you accept"),
    "perfil.sin-causas": (
        "Con tus respuestas, lo básico basta para empezar.",
        "From your answers, the basics are enough to start with.",
    ),
    "perfil.respuestas": ("Tus respuestas", "Your answers"),
    "perfil.sin-respuesta": ("Sin respuesta", "No answer"),
    "perfil.cambiar": ("Cambiar respuestas", "Change answers"),
    "perfil.ver-ayuda": ("Ver ayuda", "See help"),
    "perfil.ver-plan": ("Ver mi plan", "See my plan"),

    # P4 · Plan
    "plan.progreso": ("%1$lld de %2$lld", "%1$lld of %2$lld"),
    "plan.progreso.a11y": ("%1$lld de %2$lld medidas hechas", "%1$lld of %2$lld measures done"),
    "plan.hechas": ("medidas hechas", "measures done"),
    "plan.nivel.a11y": ("Abre tu perfil", "Opens your profile"),
    "plan.se-nota": ("Otros pueden notarlo", "Others may notice"),
    "plan.hecha-hace": ("Hecha %@", "Done %@"),
    "plan.filtro-vacio": ("No hay medidas de esta área en tu plan.", "No measures from this area in your plan."),
    "plan.fallo-guardar": (
        "No se ha podido guardar el último cambio. Lo intentaremos otra vez.",
        "The last change could not be saved. We will try again.",
    ),
    "plan.vacio.titulo": ("Todavía no hay muro", "No wall yet"),
    "plan.vacio.texto": (
        "Responde unas pocas preguntas y aquí aparecerá tu plan, ordenado.",
        "Answer a few questions and your plan will appear here, in order.",
    ),
    "plan.vacio.seguir": ("Seguir donde lo dejaste", "Pick up where you left off"),
    "plan.logro.titulo": ("Tu muro está en pie", "Your wall is standing"),
    "plan.logro.texto": (
        "Has hecho todo lo que hoy te proponíamos. Vuelve cuando cambie algo en tu vida.",
        "You have done everything suggested for now. Come back when something in your life changes.",
    ),
    "plan.logro.revisar": ("Revisar respuestas", "Review answers"),

    # P5 · Medida
    "medida.minutos": ("%lld min", "%lld min"),
    "medida.minutos.a11y": ("%lld minutos", "%lld minutes"),
    "medida.porque": ("Por qué", "Why"),
    "medida.porque-a-ti": ("Por qué a ti", "Why you"),
    "medida.coste": ("Qué te cuesta", "What it costs you"),
    "medida.pasos": ("Pasos", "Steps"),
    "medida.paso.a11y": ("Paso %1$lld. %2$@", "Step %1$lld. %2$@"),
    "medida.version": (
        "Los nombres pueden cambiar un poco según tu versión de iOS o de la app.",
        "Names may differ slightly depending on your version of iOS or the app.",
    ),
    "medida.comprobar": ("Cómo comprobarlo", "How to check"),
    "medida.saber-mas": ("Para saber más", "Learn more"),
    "medida.hecha": ("Marcar como hecha", "Mark as done"),
    "medida.posponer": ("Posponer", "Postpone"),
    "medida.posponer.7": ("7 días", "7 days"),
    "medida.posponer.30": ("30 días", "30 days"),
    "medida.deshacer": ("Deshacer", "Undo"),
    "medida.estado.hecha": ("Hecha el %@", "Done on %@"),
    "medida.estado.noAplica": ("Marcada como «No me aplica».", "Marked as “Not for me”."),
    "medida.detectado.codigo": (
        "Detectado en este iPhone. Vemos que hay código, no su longitud.",
        "Detected on this iPhone. We can see a passcode is set, not how long it is.",
    ),
    "medida.detectado.biometria": (
        "Detectado en este iPhone. Vemos que hay una cara o una huella registrada, no de quién es.",
        "Detected on this iPhone. We can see a face or fingerprint is enrolled, not whose it is.",
    ),
    "fuente.abrir.a11y": ("Se abre en el navegador, tras confirmar", "Opens in the browser, after you confirm"),

    # P6 · Modos
    "modos.texto": (
        "Listas por fases para un momento concreto. Actívalas cuando las necesites.",
        "Step-by-step lists for a specific moment. Turn them on when you need them.",
    ),
    "modo.activo": ("Activo", "Active"),
    "modo.activar": ("Activar", "Turn on"),
    "modo.terminar": ("Terminar", "Finish"),
    "modo.fase": ("Fase %lld", "Phase %lld"),
    "modo.progreso": ("Fase %1$lld de %2$lld · %3$lld de %4$lld", "Phase %1$lld of %2$lld · %3$lld of %4$lld"),
    "modo.fecha": ("Fecha (opcional)", "Date (optional)"),
    "modo.fecha.poner": ("Añadir", "Add"),
    "modo.fecha.quitar": ("Quitar la fecha", "Remove the date"),
    "modo.propio.marcar.a11y": ("Toca dos veces para marcarla como hecha", "Double tap to mark it as done"),
    "modo.propio.desmarcar.a11y": ("Toca dos veces para desmarcarla", "Double tap to unmark it"),
    "ruptura.antes.titulo": ("Antes de seguir", "Before you go on"),
    "ruptura.antes.ayuda": ("Ver ayuda", "See help"),
    "ruptura.antes.seguir": ("Seguir", "Continue"),
    "ruptura.pie.nota": (
        "Los enlaces se abren en el navegador y quedan en su historial.",
        "Links open in the browser and stay in its history.",
    ),

    # P7 · Ayuda
    "ayuda.peligro": ("Si hay peligro ahora", "If you are in danger now"),
    "ayuda.llamar": ("Llamar al %@", "Call %@"),
    "ayuda.correo": ("Correo: %@", "Email: %@"),
    "ayuda.abrir-web": ("Abrir web", "Open website"),
    "ayuda.sin-verificar": (
        "Consulta el teléfono y el horario en su web.",
        "Check the phone number and hours on their website.",
    ),
    "salida.llamada.titulo": ("¿Llamar al %@?", "Call %@?"),
    "salida.llamada.mensaje": (
        "La llamada puede quedar en el registro de este teléfono, en otros dispositivos con tu cuenta y en "
        "la factura. Si te preocupa que alguien lo vea, llama desde otro teléfono.",
        "The call may show in this phone's call log, on other devices with your account and on the bill. "
        "If you are worried someone will see it, call from another phone.",
    ),
    "salida.llamada.confirmar": ("Llamar", "Call"),
    "salida.enlace.titulo": ("¿Abrir en el navegador?", "Open in the browser?"),
    "salida.enlace.mensaje": (
        "La página quedará en el historial del navegador y puede verse en otros dispositivos con tu cuenta. "
        "Si te preocupa que alguien la vea, usa otro dispositivo.",
        "The page will stay in the browser's history and may show on other devices with your account. "
        "If you are worried someone will see it, use another device.",
    ),
    "salida.enlace.confirmar": ("Abrir", "Open"),

    # P8 · Ajustes
    "ajustes.privacidad": ("Privacidad", "Privacy"),
    "ajustes.bloqueo.faceid": ("Pedir Face ID al abrir", "Ask for Face ID on opening"),
    "ajustes.bloqueo.touchid": ("Pedir Touch ID al abrir", "Ask for Touch ID on opening"),
    "ajustes.bloqueo.codigo": ("Pedir el código al abrir", "Ask for the passcode on opening"),
    "ajustes.bloqueo.sin-codigo": ("Pon primero un código en tu iPhone", "Set a passcode on your iPhone first"),
    "ajustes.revision": ("Revisión", "Review"),
    "ajustes.recordatorio": ("Recordatorio", "Reminder"),
    "ajustes.recordatorio.no": ("No", "Off"),
    "ajustes.recordatorio.dias": ("Cada %lld días", "Every %lld days"),
    "ajustes.recordatorio.sigilo": (
        "Si otra persona ve tus notificaciones, quizá prefieras dejarlo apagado.",
        "If someone else sees your notifications, you may prefer to leave this off.",
    ),
    "ajustes.recordatorio.sin-permiso": (
        "Las notificaciones de Parapeto están desactivadas en los ajustes del iPhone.",
        "Notifications for Parapeto are turned off in the iPhone settings.",
    ),
    "ajustes.tu-plan": ("Tu plan", "Your plan"),
    "ajustes.pais": ("País", "Country"),
    "ajustes.rehacer": ("Rehacer el cuestionario", "Redo the questions"),
    "ajustes.copia": (
        "Tus datos no entran en la copia de seguridad: no pasan a un iPhone nuevo.",
        "Your data is not included in the backup: it does not move to a new iPhone.",
    ),
    "ajustes.acerca": ("Acerca de", "About"),
    "ajustes.limites": ("Límites de Parapeto", "Limits of Parapeto"),
    "ajustes.rastro": ("Qué rastro deja la app", "Traces this app leaves"),
    "ajustes.politica": ("Política de privacidad (web)", "Privacy policy (website)"),
    "ajustes.soporte": ("Soporte (web)", "Support (website)"),
    "ajustes.fuentes": ("Fuentes y licencias", "Sources and licences"),
    "ajustes.version": ("Versión", "Version"),
    "ajustes.version.valor": (
        "%1$@ (%2$@)",
        "%1$@ (%2$@)",
    ),
    "limites.pasos": (
        "Los pasos están escritos para una versión concreta de iOS y no todos se han podido comprobar en "
        "un iPhone. Si un nombre no coincide, busca el más parecido.",
        "The steps are written for one specific version of iOS and not all of them could be checked on an "
        "iPhone. If a name does not match, look for the closest one.",
    ),
    "limites.bloqueo": (
        "El bloqueo evita que quien coja el teléfono desbloqueado abra Parapeto. No protege frente a quien "
        "conoce el código del iPhone. La app no oculta que está instalada y, aunque la elimines, sigue en tu "
        "historial de compras del App Store.",
        "The lock stops someone who picks up your unlocked phone from opening Parapeto. It does not "
        "protect against someone who knows the iPhone passcode. The app does not hide that it is installed "
        "and, even if you delete it, it stays in your App Store purchase history.",
    ),
    # Lo que otra persona puede ver. Comprobado en la ayuda de Apple (108091, 118212, 105062 y
    # manual del iPhone) el 2026-12-26; las direcciones están en LEGAL.md.
    "rastro.1": (
        "Parapeto no se disimula. Su nombre y su icono se ven en la pantalla de inicio, y cualquiera puede "
        "buscar para qué sirve.",
        "Parapeto does not disguise itself. Its name and icon show on the Home Screen, and anyone can look "
        "up what it is for.",
    ),
    "rastro.2": (
        "Queda en el historial de compras de tu cuenta de Apple, aunque sea gratis y aunque la elimines. "
        "Quien pueda entrar en esa cuenta puede verlo.",
        "It stays in your Apple Account's purchase history, even though it is free and even if you delete "
        "it. Anyone who can get into that account can see it.",
    ),
    "rastro.3": (
        "Si compartes compras con En Familia, el resto del grupo puede verla entre tus apps. En el App "
        "Store puedes ocultarla de esa lista, pero seguirá en el historial completo de compras.",
        "If you share purchases with Family Sharing, the rest of the group can see it among your apps. In "
        "the App Store you can hide it from that list, but it stays in the full purchase history.",
    ),
    "rastro.4": (
        "Puede instalarse sola en otros dispositivos con tu cuenta de Apple si tienen activadas las "
        "descargas automáticas de apps.",
        "It may install itself on other devices with your Apple Account if automatic app downloads are "
        "turned on there.",
    ),
    "rastro.5": (
        "Desde iOS 18 puedes bloquearla u ocultarla en este iPhone. Oculta, sigue en Ajustes > Apps > Apps "
        "ocultas, y el cambio no llega a tus otros dispositivos.",
        "From iOS 18 you can lock or hide it on this iPhone. When hidden, it is still listed in Settings > "
        "Apps > Hidden Apps, and the change does not reach your other devices.",
    ),
    "rastro.6": (
        "El recordatorio está apagado hasta que lo actives. Muestra el nombre de la app y «Tienes una "
        "revisión pendiente», también en la pantalla bloqueada si tus ajustes lo permiten.",
        "The reminder is off until you turn it on. It shows the app's name and “You have a review "
        "pending”, also on the Lock Screen if your settings allow it.",
    ),
    "rastro.7": (
        "Si alguien controla este teléfono o tu cuenta, quizá sea mejor pedir ayuda desde un dispositivo "
        "que esa persona no toque. Eliminar la app también puede notarse. En Ayuda tienes los teléfonos.",
        "If someone controls this phone or your account, it may be better to ask for help from a device "
        "they never touch. Deleting the app can be noticed too. The phone numbers are in Help.",
    ),
    "privacidad.1": (
        "Parapeto no recoge ningún dato. No tiene cuentas, analítica ni publicidad, y no se conecta a internet.",
        "Parapeto collects no data. It has no accounts, analytics or advertising, and it does not connect "
        "to the internet.",
    ),
    "privacidad.2": (
        "Tus respuestas, tu plan y tu progreso se guardan en un único fichero de este iPhone. Si el iPhone "
        "tiene código, iOS lo cifra mientras está bloqueado. Queda fuera de la copia de seguridad.",
        "Your answers, plan and progress are kept in a single file on this iPhone. If the iPhone has a "
        "passcode, iOS encrypts it while the phone is locked. It is left out of the backup.",
    ),
    "privacidad.3": (
        "Solo se guardan las opciones que eliges y algunas fechas. No hay texto libre, nombres ni contactos.",
        "Only the options you choose and a few dates are stored. There is no free text, no names and no contacts.",
    ),
    "privacidad.4": (
        "Cuando tocas un enlace o un teléfono, Parapeto te pide confirmación y lo abre en el navegador o "
        "en la app Teléfono. Lo que quede registrado allí ya no depende de Parapeto.",
        "When you tap a link or a phone number, Parapeto asks you to confirm and opens it in the browser "
        "or the Phone app. What is recorded there is outside Parapeto's control.",
    ),
    "privacidad.5": (
        "Si activas el bloqueo, iOS comprueba tu cara, tu huella o tu código; Parapeto solo recibe un sí o "
        "un no. Para las comprobaciones automáticas solo sabe si hay código y si hay una cara o una huella "
        "registrada.",
        "If you turn on the lock, iOS checks your face, fingerprint or passcode; Parapeto only receives a "
        "yes or a no. For the automatic checks it only knows whether a passcode is set and whether a face "
        "or fingerprint is enrolled.",
    ),
    "privacidad.6": (
        "El recordatorio es una notificación local con un texto neutro. «Borrar todo» elimina el fichero y "
        "cancela las notificaciones.",
        "The reminder is a local notification with neutral wording. “Erase everything” deletes the file "
        "and cancels the notifications.",
    ),
    "fuentes.nota": (
        "Parapeto no está afiliada ni avalada por estas organizaciones. Los textos son propios; las guías "
        "citadas pertenecen a sus autores.",
        "Parapeto is not affiliated with or endorsed by these organisations. The text is our own; the "
        "guides cited belong to their authors.",
    ),
    "fuentes.licencia": ("Consultada el %@.", "Consulted on %@."),
    "recordatorio.cuerpo": ("Tienes una revisión pendiente.", "You have a review pending."),

    # P9 · Bloqueo, borrado y estados de datos (DISENO 9)
    "bloqueo.razon": ("Desbloquear Parapeto", "Unlock Parapeto"),
    "bloqueo.desbloquear": ("Desbloquear", "Unlock"),
    "bloqueo.fallo": ("No se ha podido comprobar que eres tú.", "We could not confirm it is you."),
    "bloqueo.borrar": ("Borrar datos", "Erase data"),
    "bloqueo.nota": (
        "Evita que quien coja el teléfono desbloqueado abra Parapeto. No protege frente a quien conoce el "
        "código del iPhone.",
        "Stops someone who picks up your unlocked phone from opening Parapeto. It does not protect against "
        "someone who knows the iPhone passcode.",
    ),
    "bloqueo.oferta.titulo": (
        "¿Quieres que Parapeto pida %@ al abrirse?",
        "Do you want Parapeto to ask for %@ when it opens?",
    ),
    "bloqueo.oferta.faceid": ("Face ID", "Face ID"),
    "bloqueo.oferta.touchid": ("Touch ID", "Touch ID"),
    "bloqueo.oferta.codigo": ("el código", "the passcode"),
    "bloqueo.oferta.activar": ("Activar", "Turn on"),
    "bloqueo.oferta.ahora-no": ("Ahora no", "Not now"),
    "borrado.titulo": ("Borrar todo", "Erase everything"),
    # Texto corregido de DISENO 9.2: sin la palabra que el validador de contenido prohíbe.
    "borrado.texto": (
        "Se borran las respuestas, el plan y el progreso de este iPhone. No se puede deshacer. No asegura "
        "que un análisis forense del dispositivo no recupere restos.",
        "This erases your answers, plan and progress from this iPhone. It cannot be undone. It cannot "
        "ensure that a forensic analysis of the device could not recover traces.",
    ),
    "borrado.mantener": ("Mantén pulsado para borrar", "Hold to erase"),
    "borrado.cuenta": ("Borrando en %lld…", "Erasing in %lld…"),
    "borrado.error": ("No se ha podido borrar todo. Inténtalo otra vez.", "Not everything could be erased. Try again."),
    "datos.version-nueva": ("Estos datos son de una versión más nueva", "This data is from a newer version"),
    "datos.ilegibles": ("No se han podido leer tus datos", "Your data could not be read"),
    "datos.texto": (
        "Puedes actualizar la app o borrar y empezar de nuevo.",
        "You can update the app, or erase and start again.",
    ),
    "datos.borrar": ("Borrar y empezar", "Erase and start again"),
}

# Claves que el código forma con un valor: prefijo → sufijos que deben existir.
DINAMICAS = {
    "area.": ["iphone", "cuentas", "comunicaciones", "redes", "viajes", "huella"],
    "ambito.": ["es", "gb", "int"],
    "pais.": ["es", "gb", "otro"],
    "tramo.": ["empieza", "despues", "conCuidado", "masAdelante", "tocaRevisar", "hechas", "descartadas"],
    "medida.detectado.": ["codigo", "biometria"],
    "rastro.": ["1", "2", "3", "4", "5", "6", "7"],
    "privacidad.": ["1", "2", "3", "4", "5", "6"],
    "bienvenida.2.limite.": ["1", "2", "3"],
    "bienvenida.3.linea.": ["1", "2", "3"],
}
DINAMICAS_SUELTAS = [
    "bienvenida.1.titulo", "bienvenida.2.titulo", "bienvenida.3.titulo",
    "coste.1", "coste.2", "coste.3", "coste.1.a11y", "coste.2.a11y", "coste.3.a11y",
    "nivel.1", "nivel.2", "nivel.3", "nivel.4",
]

PROHIBIDAS = [
    "anónim", "anonim", "anonym", "100 %", "100%", "garantiz", "guarantee", "imposible de rastrear",
    "untraceable", "indetectable", "undetectable", "infalible", "a prueba de", "hackear", "hack",
]
HUECO = re.compile(r"%(?:\d+\$)?(?:lld|@)")


def problemas():
    fallos = []
    usadas = set()
    for fichero in sorted(CODIGO.rglob("*.swift")):
        texto = fichero.read_text(encoding="utf-8")
        for clave in re.findall(r'\bT\("([^"\\]+)"', texto):
            usadas.add(clave)
        for clave in re.findall(r'\bcabecera(?:Apartado)?\("([^"\\]+)"', texto):
            usadas.add(clave)
    for prefijo, sufijos in DINAMICAS.items():
        usadas.update(prefijo + sufijo for sufijo in sufijos)
    usadas.update(DINAMICAS_SUELTAS)

    for clave in sorted(usadas - set(TEXTOS)):
        fallos.append(f"clave usada en el código y sin texto: {clave}")
    for clave in sorted(set(TEXTOS) - usadas):
        fallos.append(f"texto que el código no usa: {clave}")

    for clave, (es, en) in TEXTOS.items():
        for idioma, valor in (("es", es), ("en", en)):
            if not valor.strip():
                fallos.append(f"{clave} ({idioma}): vacío")
            minusculas = valor.lower()
            for palabra in PROHIBIDAS:
                if palabra in minusculas:
                    fallos.append(f"{clave} ({idioma}): palabra prohibida «{palabra}»")
            for palabra in re.findall(r"\b[A-ZÁÉÍÓÚÑ]{4,}\b", valor):
                fallos.append(f"{clave} ({idioma}): mayúsculas sostenidas «{palabra}»")
            if "!" in valor or "¡" in valor:
                fallos.append(f"{clave} ({idioma}): exclamación")
        if sorted(HUECO.findall(es)) != sorted(HUECO.findall(en)):
            fallos.append(f"{clave}: los huecos no coinciden entre es y en")
        if "%" in HUECO.sub("", es) or "%" in HUECO.sub("", en):
            fallos.append(f"{clave}: hueco que no es %lld ni %@")
    return fallos


def catalogo():
    cadenas = {}
    for clave in sorted(TEXTOS):
        es, en = TEXTOS[clave]
        cadenas[clave] = {
            "extractionState": "manual",
            "localizations": {
                "en": {"stringUnit": {"state": "translated", "value": en}},
                "es": {"stringUnit": {"state": "translated", "value": es}},
            },
        }
    datos = {"sourceLanguage": "es", "strings": cadenas, "version": "1.0"}
    return json.dumps(datos, ensure_ascii=False, indent=2, separators=(",", " : ")) + "\n"


def huecos_y_argumentos():
    """Cada T("clave", …) pasa tantos argumentos como huecos tiene el texto. Un hueco de más
    no da error al compilar: lee memoria ajena y cierra la app al abrir la pantalla."""
    fallos = []
    for fichero in sorted(CODIGO.rglob("*.swift")):
        codigo = fichero.read_text(encoding="utf-8")
        for llamada in re.finditer(r'\bT\("([^"\\]+)"', codigo):
            if llamada[1] not in TEXTOS:
                continue
            posicion, nivel, argumentos = llamada.end(), 1, 0
            while nivel and posicion < len(codigo):
                letra = codigo[posicion]
                nivel += (letra in "([") - (letra in ")]")
                argumentos += letra == "," and nivel == 1
                posicion += 1
            huecos = len(re.findall(r"%(?:\d\$)?(?:lld|@)", TEXTOS[llamada[1]][0]))
            if huecos != argumentos:
                fallos.append(f"{fichero.name}: «{llamada[1]}» tiene {huecos} huecos y recibe {argumentos} argumentos")
    return fallos


def main():
    fallos = problemas() + huecos_y_argumentos()
    if fallos:
        for fallo in fallos:
            print("ERROR:", fallo)
        return 1
    salida = catalogo()
    if "--comprobar" in sys.argv:
        if DESTINO.read_text(encoding="utf-8") != salida:
            print("ERROR: Localizable.xcstrings no coincide con la tabla; ejecuta generar_textos.py")
            return 1
        print(f"Textos de la interfaz: {len(TEXTOS)} claves, al día.")
        return 0
    DESTINO.write_text(salida, encoding="utf-8")
    print(f"Textos de la interfaz: {len(TEXTOS)} claves escritas en {DESTINO.relative_to(RAIZ)}.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
