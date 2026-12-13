# Mortoize's Realm Tools · esES

## Primeros pasos

Realm Tools 0.5.0-alpha1 ofrece un espacio compacto de ElvUI para WotLK3.3.5a/12340. Ábrelo con /mrealm o el icono azul/dorado; clic derecho abre ajustes. Al entrar se comprueban automáticamente conexión y módulos una vez. GM mode envía .gm on/off directamente; el servidor confirma la marca. Apply/OK ejecuta sin segunda confirmación.  Los nombres existentes se escriben; Class de un personaje nuevo es desplegable.

## Funciones GM

714 rutas nativas verificadas con búsqueda local, formularios, favoritos y ayuda; herramientas Item, Level/Talent y dinero protegido. Profesión combina rango, Skill actual/máximo y recetas de trainer activadas por defecto. Elige el catálogo del servidor verificado.1477 Spells de trainer se cargan por profesión; se omiten requisitos desconocidos. No se puede leer el Spellbook de otro jugador. Es enseñanza GM. Todas las recetas + Skill máximo es una operación nativa separada con recetas válidas de Quest/drop/vendedor. Riding hasta300. SELF usa clic físico seguro original y prueba guid. Stop, cambio de objetivo/formulario/página, combate, error o timeout detienen los pasos pendientes sin repetición; se conservan resultados parciales. Objetivo anterior requiere otro clic. Summon/Appear propio está bloqueado. Resultados ajustados al contenido y respuesta nativa exacta; errores aislados por espacio. RBAC nativo vigente.

## Playerbots y equipos

Playerbots separa controles, lista, equipo, opciones avanzadas, InspectData/GearLens, invitaciones y cuentas/bots del mundo. Seis perfiles editables para Party 5/Raid 10/Raid 25 incluyen miembros existentes. Revisa cuotas de Class, roles y Specs planeadas. Cada addclass espera la GUID/Class correcta y una lista nativa reciente. El plan no demuestra preparación real. FastForward opcional prepara solo bots nuevos y espera cada finalización nativa. Stop/timeout no repite cambios; un ingreso incierto conserva recuperación tras un reload normal. InspectData gestiona inspect/caché, GearLens calcula GS/GLS separados y RaidCooldowns opcional gestiona invitaciones. No se sustituyen socios ausentes. Algunos resultados solo aparecen en el registro del servidor.

## FastForward

FastForward 0.5.0-alpha1: nombre existente o propio, Level/equipo/Spec y Apply. Para nuevo personaje, cuenta/Class/Spec y Prepare; créalo tú, el primer inicio compatible prepara al personaje. Las reservas no caducan. Lista unificada: carga automática de todos los estados al abrir (vigencia30s), filtros del servidor por personaje/estado/Class/cuenta/origen,20 filas por página. Cancel/Retry/Restore consultan Status automáticamente si hace falta y envían una operación con ID único. Timeout no repite cambios. Reservas antiguas caducadas esperan Restore explícito. Se conservan UTC, revisión, intentos e historial paginado. Hasta32 registros locales; concilia solicitudes pendientes por ID exacto, Forget solo elimina seguimiento local. Los nuevos bots conservan Preview/GUID.

## Dungeon Master y módulos

Dungeon Master separa Expedición, Roguelike, sesión actual, NPC/récords y Administración. Líder, Party5/Raid10/Raid25 y Normal/Heroic/Mythic. Perfil verificado no en vivo:6 bandas de dificultad con nombres,9 temas y aleatorio0; IDs personalizados explícitos. El tier aumenta aparte, umbrales Affix3/7/10. Status solo cuenta sesiones globales, no lista ni verifica configuración. In/Out conserva sesión, Leave finaliza tu expedición; Inspect/End de otra requiere ID exacto. Última observación no es estado en vivo. NPC/récords exige diálogo abierto y mismo GUID/menú. Limpiar Cooldown afecta todos los miembros conectados del grupo o solo a ti si estás solo. No cambia GM automáticamente. Instance Tools sigue precios NPC; Treasure tiene5 comandos.

## Datos y recuperación

Ajustes por personaje y diario FF de account (máximo32 registros) permanecen separados. Account, comandos/respuestas y100 entradas de historial quedan en RAM. Se conservan esquemas nuevos y conflictos. Reload/logout guarda; un fallo puede perder cambios sin guardar. Stop no revierte operaciones enviadas. Los resultados privados caducan a los60s o al cerrar. No se escriben SavedVariables ajenas. La interfaz nativa, combat y resultados reales requieren aceptación aparte.
