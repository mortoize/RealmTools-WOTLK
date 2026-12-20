local _,ns=...
local en={
 spec_title="Spec and equipment",spec_apply="Change Spec + rebuild gear",spec_limit="Item level cap (optional)",spec_choose="Enter the name of an owned level 80 group bot above, or select it in the roster.",
 spec_conditions="Conditions and effect",spec_boundary="Available between fights, including inside raids. One owned level 80 bot at a time; keep it nearby. Requires InspectData API3. Reset destroys worn gear and generates new equipment within server limits; this can reduce item level. Talent selection also initializes glyphs and resets custom AI switches. Follow/Stay and observed encounter strategies are restored. Raid membership, MT/MA assignments and binds remain; review assignments when a Tank becomes DPS. An observed result does not prove optimal stats or raid performance. Stop/close/combat cancels unsent steps; sent changes are not undone or retried.",
 spec_role_tank="Tank",spec_role_healer="Healer",spec_role_dps="DPS",spec_idle="Choose the bot and desired PvE Spec. The action can be used again for the next boss.",
 spec_running="Changing Spec and equipment...",spec_stopped="Stopped; review the partial result before starting again.",spec_observed="Gear rebuild accepted by the server; fresh Talent and complete equipment observed. Check weapon, stats and actual performance before pulling.",
 spec_stage_start="Checking access and roster",spec_stage_identity="Checking bot and master",spec_stage_before="Reading the current state",spec_stage_presets="Reading native presets",spec_stage_talent="Changing / checking actual Talent",spec_stage_ai="Setting / reading combat AI",spec_stage_movement="Restoring Follow/Stay",spec_stage_gear="Rebuilding / inspecting equipment",spec_stage_result="Reading the final state",
 spec_gear_sent="Gear reset was sent once; cancellation cannot restore the old gear.",spec_talent_sent="Talent change was sent; gear reset has not been sent.",spec_no_change="No Talent change or gear reset sent.",
 spec_bad_preset="The exact preset is missing or its native list is incomplete/invalid.",spec_bad_limit="Enter an item level from 7 to 99999, or leave empty for the server limit.",spec_unit_unknown="The bot must be connected, alive, level 80 and safely observable; combat state must be known.",spec_who_mismatch="Bot Class, master or Talent totals do not match. Gear reset was blocked.",spec_ai_mismatch="The requested AI or Follow/Stay state was not observed. Further steps stopped.",spec_inspect_mismatch="Fresh native Talent/equipment does not match, or is incomplete. Check the partial result.",spec_uncertain="No usable native reply or fresh inspect arrived. Unsent steps stopped; no mutation will be retried."
}
local hu={
 spec_title="Spec és felszerelés",spec_apply="Specváltás + új felszerelés",spec_limit="Item level korlát (opcionális)",spec_choose="Fent add meg egy saját, 80-as csoportbot nevét, vagy válaszd ki a névsorban.",
 spec_conditions="Feltételek és hatás",spec_boundary="Harcok között raidben is használható. Egyszerre egy saját, 80-as botot kezel; maradjon a közelben. InspectData API3 szükséges. A reset törli a viselt geart, majd a szerver korlátai között új felszerelést generál; az item level csökkenhet is. A Talent-választás glyphöket inicializál és reseteli az egyedi AI-kapcsolókat. A Follow/Stay és a megfigyelt encounterstratégiák visszaállnak. A raidtagság, MT/MA-kijelölés és bind megmarad; Tank -> DPS váltáskor nézd át a kijelölést. A megfigyelt eredmény nem bizonyít optimális statokat vagy raidteljesítményt. Stop/bezárás/combat törli a még el nem küldött lépéseket; az elküldött változtatást nem vonja vissza és nem ismétli.",
 spec_role_tank="Tank",spec_role_healer="Healer",spec_role_dps="DPS",spec_idle="Válaszd ki a botot és a kívánt PvE Specet. A következő bossnál újra használhatod.",
 spec_running="Spec- és felszerelésváltás folyamatban...",spec_stopped="Leállt; új indítás előtt ellenőrizd a részeredményt.",spec_observed="A szerver elfogadta a gear-újraépítést; friss Talent és teljes felszerelés megfigyelve. Pull előtt ellenőrizd a fegyvert, statokat és a tényleges működést.",
 spec_stage_start="Jogosultság és névsor ellenőrzése",spec_stage_identity="Bot és master ellenőrzése",spec_stage_before="Jelenlegi állapot olvasása",spec_stage_presets="Natív presetek olvasása",spec_stage_talent="Talent váltása / tényleges ellenőrzése",spec_stage_ai="Combat AI beállítása / olvasása",spec_stage_movement="Follow/Stay visszaállítása",spec_stage_gear="Felszerelés újraépítése / inspect",spec_stage_result="Végállapot olvasása",
 spec_gear_sent="A gear-reset egyszer elküldve; a megszakítás nem állítja vissza a régi geart.",spec_talent_sent="A Talent-váltás elküldve; gear-reset még nem ment ki.",spec_no_change="Talent-váltás és gear-reset még nem ment ki.",
 spec_bad_preset="A pontos preset hiányzik, vagy a natív lista hiányos/hibás.",spec_bad_limit="7 és 99999 közötti item levelt adj meg, vagy hagyd üresen a szerverkorláthoz.",spec_unit_unknown="A bot legyen online, élő, 80-as és biztonságosan megfigyelhető; ismert combatállapot szükséges.",spec_who_mismatch="A bot Classa, mastere vagy Talent-pontjai eltérnek. A gear-reset letiltva.",spec_ai_mismatch="A kért AI vagy Follow/Stay állapot nem figyelhető meg. A további lépések leálltak.",spec_inspect_mismatch="A friss natív Talent/felszerelés eltér, vagy hiányos. Ellenőrizd a részeredményt.",spec_uncertain="Nem érkezett használható natív válasz vagy friss inspect. A további lépések leálltak; nincs módosításismétlés."
}
for key,value in pairs(en) do ns.RT.messages.enUS[key]=value end
for key,value in pairs(hu) do ns.RT.messages.huHU[key]=value end
ns.RT.messages.enUS.role_premade="Premade · Class / Spec"
ns.RT.messages.huHU.role_premade="Premade · Class / Spec"
ns.RT.messages.enUS.role_always="Choose Class/Spec for new bots, then Assemble. An existing bot Spec selection immediately changes Talent, AI and gear together. Level80 bots; server gear limits apply."
ns.RT.messages.huHU.role_always="Az új helyeken válassz Class/Specet, majd Összeállítás. Meglévő bot Spec-választása azonnal együtt állítja át a Talentet, AI-t és geart. 80-as botok; a szerver gearkorlátai érvényesek."
ns.RT.messages.enUS.role_reset_effect="Changes this owned bot’s Talent and AI, then erases worn gear and rebuilds it for the role. Uses server limits. Stops on combat, missing verification or rejection; no retry."
ns.RT.messages.huHU.role_reset_effect="A saját bot Talentje és AI-ja átáll, majd a viselt gear törlődik és az új szerephez újraépül. Szerverkorlátokkal. Combat, hiányzó ellenőrzés vagy tiltás leállítja; nincs ismétlés."
ns.RT.messages.enUS.role_use_spec="Choose the bot Spec in Premade or its character menu. Role assignment always includes Talent, AI and gear; a standalone main-role Strategy switch is unavailable."
ns.RT.messages.huHU.role_use_spec="A bot Spec-jét a Premade listában vagy a karaktermenüben válaszd. A szerepváltás mindig együtt kezeli a Talentet, AI-t és geart; külön főszerep-Strategy váltás nincs."
ns.RT.messages.enUS.spec_gear_acknowledged="The server accepted the gear rebuild; fresh equipment verification follows."
ns.RT.messages.huHU.spec_gear_acknowledged="A szerver elfogadta a gear-újraépítést; friss felszerelés-ellenőrzés következik."
ns.RT.messages.enUS.spec_gear_denied="The server denied gear rebuilding. The role change is incomplete; review the partial result."
ns.RT.messages.huHU.spec_gear_denied="A szerver letiltotta a gear-újraépítést. A szerepváltás nem teljes; ellenőrizd a részeredményt."
ns.RT.messages.enUS.spec_gear_unknown="The server did not recognize gear reset. The role change is incomplete."
ns.RT.messages.huHU.spec_gear_unknown="A szerver nem ismerte fel a gear-resetet. A szerepváltás nem teljes."
ns.RT.messages.enUS.team_role_configuring="Setting Talent / AI / gear"
ns.RT.messages.huHU.team_role_configuring="Talent / AI / gear beállítása"
ns.RT.messages.enUS.team_role_failed="Role setup stopped; inspect the partial result"
ns.RT.messages.huHU.team_role_failed="A szerepbeállítás leállt; ellenőrizd a részeredményt"
ns.RT.messages.enUS.team_roles_complete="Bot team and role setup complete"
ns.RT.messages.huHU.team_roles_complete="A botcsapat és a szerepek beállítása kész"

ns.RT.messages.enUS.team_reading_roles="Reading owned bots before role setup"
ns.RT.messages.huHU.team_reading_roles="Saját botok olvasása a szerepbeállítás előtt"
