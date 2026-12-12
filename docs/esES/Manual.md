# Mortoize's Realm Tools · esES

## Primeros pasos

Mortoize's Realm Tools 0.3.0-alpha4: espacio ElvUI compacto (900 x 560), WotLK 3.3.5a/12340 original. /mrealm o clic izquierdo en el minimapa abre la última página sin peticiones; clic derecho abre ajustes ElvUI. GM mode envía .gm on/off; la marca sólo cambia tras una respuesta exitosa del servidor y no concede permisos de cuenta. /mrealm gm abre las herramientas por separado. El botón de conexión comprueba servidor y módulos; vuelve a iniciar las acciones bloqueadas. Result muestra la respuesta y los errores. Elige módulo y tarea local a la izquierda. Objetivo sólo cuando hace falta; nombres escritos y nueva Class en lista. More -> Modules: detección manual. /mrealm botbar controla sólo bots del grupo marcados explícitamente. /mrealm help: manual; history/stop siguen disponibles. Validación nativa de interfaz, cursor, combate y rendimiento por separado.

## Funciones GM

El catálogo cubre 709 rutas nativas revisadas:665 Core y 44 registros de módulos. Categorías, búsqueda, favoritos y formularios tipados cubren los comandos GM. La búsqueda de Items es manual; ID/enlace funciona sin caché completa. Las acciones sobre la selección comprueban su identidad. Para profesiones, elige y enseña un rango entre 88 Spells verificados; después configura current/max por separado. Recetas, all-crafts y unlearn son acciones distintas; Riding termina 300. El dinero es una diferencia Gold/Silver/Copper. El fallo nativo del límite bloquea entregas directas a otros personajes y cantidades propias inseguras; usa dinero por correo. El servidor mantiene la autoridad.

## Playerbots y equipos

Playerbots separa controles, lista, equipo, opciones avanzadas, InspectData/GearLens, invitaciones y cuentas/bots del mundo. Seis perfiles editables para Party 5/Raid 10/Raid 25 incluyen miembros existentes. Revisa cuotas de Class, roles y Specs planeadas. Cada addclass espera la GUID/Class correcta y una lista nativa reciente. El plan no demuestra preparación real. FastForward opcional prepara solo bots nuevos y espera cada finalización nativa. Stop/timeout no repite cambios; un ingreso incierto conserva recuperación tras un reload normal. InspectData gestiona inspect/caché, GearLens calcula GS/GLS separados y RaidCooldowns opcional gestiona invitaciones. No se sustituyen socios ausentes. Algunos resultados solo aparecen en el registro del servidor.

## FastForward

FastForward 0.3.0-alpha4 incluye vista previa y Apply para personajes existentes, reservas, Status y Cancel. Consulta Specs y elige la pareja rol/Spec del servidor. Apply requiere una vista previa coincidente de menos de 30 segundos. Para un personaje nuevo: escribe la cuenta, elige Class en la lista y reserva (Administrator). Debes crear el personaje; su primer inicio activa la preparación. Antes no existe una vista previa completa del equipo. El servidor recalcula el plan al aceptar Apply; un hash distinto se avisa después de aceptarlo. Los identificadores se conservan tras recargar. Status es manual y los tiempos de espera no provocan reintentos automáticos. Cancel requiere queued/reserved confirmado recientemente. Olvidar solo borra el registro local. No se guardan cuentas ni respuestas completas. La vista estructurada muestra equipo, Talents, mejoras y objetivos de caps nativos. El reloj visible sigue la validez de 30 segundos; cambiar campos exige una nueva vista coincidente. Los caps no prueban preparación de la AI.

## Dungeon Master y módulos

Dungeon Master separa viaje/menú NPC del jugador y administración GM. In/Out conservan la expedición; Leave solicita terminarla bajo reglas del servidor. Habla con el NPC para crear expediciones y ver opciones/estadísticas. Una selección revisada se envía una vez para la misma GUID NPC y menú sin cambios. Status global no es tu estado personal. Inspect requiere sessionID; Gear analiza un personaje conectado por nombre. Una expedición activa observada bloquea crear equipo incluso tras una salida temporal; habla otra vez con el NPC al terminar. Instance Tools sigue el diálogo Reset/VoA abierto, incluidos precios y límites nativos. Treasure ofrece cinco comandos reales.

## Datos y recuperación

Solo hay una petición nativa limitada activa. El éxito del handler no demuestra el efecto; timeout sigue siendo incierto, sin repetición automática. Stop no revierte tareas aceptadas. Los ajustes del personaje guardan favoritos, ventana, hasta 32 registros FF y una recuperación de equipo. Borradores, respuestas y 100 entradas del historial quedan en RAM. Los secretos se enmascaran; las respuestas privadas se borran a los 60 segundos o al cerrar y no se exportan normalmente. Un cierre inesperado antes del guardado de WoW puede perder recuperación. Inspect antiguo, respuestas parciales y caps no prueban preparación para un encounter. Se respetan los responsables nativos y SavedVariables ajenos.
