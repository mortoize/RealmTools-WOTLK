# Mortoize's Realm Tools · esES

## Primeros pasos

Realm Tools 0.4.0-alpha2 ofrece un espacio compacto de ElvUI para WotLK3.3.5a/12340. Ábrelo con /mrealm o el icono azul/dorado; clic derecho abre ajustes. Al entrar se comprueban automáticamente conexión y módulos una vez. GM mode envía .gm on/off directamente; el servidor confirma la marca. Apply/OK ejecuta sin segunda confirmación.  Los nombres existentes se escriben; Class de un personaje nuevo es desplegable.

## Funciones GM

El catálogo cubre 709 rutas nativas revisadas:665 Core y 44 registros de módulos. Categorías, búsqueda, favoritos y formularios tipados cubren los comandos GM. La búsqueda de Items es manual; ID/enlace funciona sin caché completa. Las acciones sobre la selección comprueban su identidad. Para profesiones, elige y enseña un rango entre 88 Spells verificados; después configura current/max por separado. Recetas, all-crafts y unlearn son acciones distintas; Riding termina 300. El dinero es una diferencia Gold/Silver/Copper. El fallo nativo del límite bloquea entregas directas a otros personajes y cantidades propias inseguras; usa dinero por correo. El servidor mantiene la autoridad.

## Playerbots y equipos

Playerbots separa controles, lista, equipo, opciones avanzadas, InspectData/GearLens, invitaciones y cuentas/bots del mundo. Seis perfiles editables para Party 5/Raid 10/Raid 25 incluyen miembros existentes. Revisa cuotas de Class, roles y Specs planeadas. Cada addclass espera la GUID/Class correcta y una lista nativa reciente. El plan no demuestra preparación real. FastForward opcional prepara solo bots nuevos y espera cada finalización nativa. Stop/timeout no repite cambios; un ingreso incierto conserva recuperación tras un reload normal. InspectData gestiona inspect/caché, GearLens calcula GS/GLS separados y RaidCooldowns opcional gestiona invitaciones. No se sustituyen socios ausentes. Algunos resultados solo aparecen en el registro del servidor.

## FastForward

FastForward 0.4.0-alpha2: FastForward: elige nombre, Level, equipo y Spec, y pulsa Apply una vez. La Class propia se conoce localmente; otros nombres se resuelven tras una pausa al escribir. La Spec determina el rol. Read Specs y Preview son opcionales. Para un personaje nuevo introduce account, Class/Spec y Prepare; tú creas el personaje y su primer acceso compatible inicia la preparación. Reserva, cola, traslado, finalización y error son estados distintos. El plazo viene del servidor; llegar a cero localmente no prueba caducidad. El diario de account persiste al cambiar de personaje. Las consultas de estado son limitadas y nunca repiten Apply. Cancel exige queued/reserved reciente; Forget solo borra el seguimiento local. Los bots conservan su verificación interna de GUID/Preview.

## Dungeon Master y módulos

Dungeon Master separa viaje/menú NPC del jugador y administración GM. In/Out conservan la expedición; Leave solicita terminarla bajo reglas del servidor. Habla con el NPC para crear expediciones y ver opciones/estadísticas. Una selección revisada se envía una vez para la misma GUID NPC y menú sin cambios. Status global no es tu estado personal. Inspect requiere sessionID; Gear analiza un personaje conectado por nombre. Una expedición activa observada bloquea crear equipo incluso tras una salida temporal; habla otra vez con el NPC al terminar. Instance Tools sigue el diálogo Reset/VoA abierto, incluidos precios y límites nativos. Treasure ofrece cinco comandos reales.

## Datos y recuperación

Ajustes por personaje y diario FF de account (máximo32 registros) permanecen separados. Account, comandos/respuestas y100 entradas de historial quedan en RAM. Se conservan esquemas nuevos y conflictos. Reload/logout guarda; un fallo puede perder cambios sin guardar. Stop no revierte operaciones enviadas. Los resultados privados caducan a los60s o al cerrar. No se escriben SavedVariables ajenas. La interfaz nativa, combat y resultados reales requieren aceptación aparte.
