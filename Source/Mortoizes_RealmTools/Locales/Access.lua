local _,ns=...
local en={
 r12_no_permission="This operation is not available to this character.",r12_unverified="The operation has not been verified.",
 r12_available_tools="Available tools",r12_checking="Checking available modules and permissions...",
 r12_no_tools="No operational tool is verified for this character. Settings, Help and the connection check remain available.",
 r11_business_complete="Server response received",r12_gm_unknown="GM mode (?)",
 r11_bot_catalog="Bot inventory",r11_rights="Module access",r11_account="Account name or id:number",
 r11_query="Read access",r11_grant="Grant",r11_revoke="Revoke",r11_effective="Effective access",r11_local="Realm grant",
 r11_own_access="Your access",r11_guest="Available through the group",r11_no_access="No use permission",
 r11_runtime_loading="Playerbots is still initializing",r11_disabled="Disabled on the server",r11_not_ready="Module is not ready",
 r11_login="Log in",r11_logout="Log out",r11_summon="Summon here",r11_revive="Revive",r11_operation="Last own operation",
 r11_pending="Queued - not completed",r11_uncertain="The result is unverified. Check the original operation; do not repeat the mutation.",
 r11_refresh="Refresh",r11_back="Back to list",r11_ai="AI data",r11_autonomous="Autonomous",r11_to_self="To my character",
 r11_held="Login is held; release it in the administration tool.",r11_no_ai="No current AI data",
 r11_actor_denied="Operator permissions changed.",r11_ff_lost="FF preparation is unavailable. The original intent has stopped.",
 r11_without_ff="Create a new plan without FF",r11_native_result="Native result"
}
local hu={
 r12_no_permission="Ez a művelet nem elérhető ennek a karakternek.",r12_unverified="A művelet elérhetősége még nem igazolt.",
 r12_available_tools="Elérhető eszközök",r12_checking="Elérhető modulok és jogosultságok ellenőrzése...",
 r12_no_tools="Ehhez a karakterhez jelenleg nincs igazolt működési eszköz. A Beállítások, Súgó és az elérhetőség ellenőrzése megmarad.",
 r11_business_complete="Szerverválasz megérkezett",r12_gm_unknown="GM mód (?)",
 r11_bot_catalog="Botkészlet",r11_rights="Moduljogok",r11_account="Accountnév vagy id:azonosító",
 r11_query="Jogok lekérdezése",r11_grant="Megadás",r11_revoke="Visszavonás",r11_effective="Hatályos hozzáférés",r11_local="Realm-engedély",
 r11_own_access="Saját hozzáférés",r11_guest="A csoport révén elérhető",r11_no_access="Nincs használati jog",
 r11_runtime_loading="A Playerbots még inicializál",r11_disabled="Szerveren kikapcsolva",r11_not_ready="A modul nem kész",
 r11_login="Beléptetés",r11_logout="Kiléptetés",r11_summon="Idehívás",r11_revive="Feltámasztás",r11_operation="Utolsó saját művelet",
 r11_pending="Várólistán - még nincs kész",r11_uncertain="Az eredmény nem igazolt. Ellenőrizd az eredeti műveletet; ne ismételd meg a módosítást.",
 r11_refresh="Frissítés",r11_back="Vissza a listához",r11_ai="AI-adatok",r11_autonomous="Önállóan",r11_to_self="Hozzám",
 r11_held="Tartós beléptetési tiltás van rajta; feloldás az admineszközben.",r11_no_ai="Nincs aktuális AI-adat",
 r11_actor_denied="Közben megváltozott az operátor jogosultsága.",r11_ff_lost="Az FF-előkészítés nem elérhető. Az eredeti szándék megállt.",
 r11_without_ff="Új terv FF nélkül",r11_native_result="Natív eredmény"
}
for k,v in pairs(en) do ns.RT.messages.enUS[k]=v end
for k,v in pairs(hu) do ns.RT.messages.huHU[k]=v end
local more={
 recovery_checking={"Refreshing available tools. Actions wait for current server permissions.","Az elérhető eszközök frissítése folyamatban. A műveletek az aktuális szerverjogra várnak."},
 recovery_available={"Available","Elérhető"},recovery_guest={"Available through the group","A csoport révén elérhető"},
 recovery_initializing={"The module is still initializing","A modul még inicializál"},
 recovery_initializing_wait={"The module is initializing. A bounded read-only check will retry while this window is open.","A modul még inicializál. Nyitott ablaknál korlátos, csak olvasó ellenőrzés próbálkozik újra."},
 recovery_disabled={"Disabled on the server","Szerveren kikapcsolva"},recovery_local_disabled={"Disabled in this addon","Az addonban kikapcsolva"},
 recovery_denied={"Use permission was not granted","Nincs használati jog"},recovery_unknown={"No verified response yet","Még nincs igazolt válasz"},
 recovery_expired={"The observation expired; refresh is required","A megfigyelés lejárt; frissítés szükséges"},
 recovery_unsupported={"The server response is not supported","A szerver válaszformátuma nem támogatott"},
 recovery_timeout={"The read timed out","A lekérdezés időtúllépéssel zárult"},recovery_connection_error={"The native read failed","A natív lekérdezés sikertelen"},
 recovery_diagnostics={"Copy diagnostics","Diagnózis másolása"},recovery_last_success={"Last successful observation: %d s ago","Utolsó sikeres megfigyelés: %d másodperce"},
 recovery_copy_hint={"Ctrl+C: copy; Escape: close","Ctrl+C: másolás; Escape: bezárás"},
 recovery_command_list={"Last native command-list read","Utolsó natív parancslista-lekérdezés"},recovery_command_gate={"Command permission","Parancsjog"},
 recovery_copy_note={"Select the text and copy it with Ctrl+C. This report contains only tool status and observation ages.","Jelöld ki a szöveget, és másold Ctrl+C-vel. A riport csak az eszközök állapotát és az adatok korát tartalmazza."},
 recovery_stance_removed={"Stance is no longer supported by this server module. Choose a supported action; the saved value was not converted.","A Stance parancsot ez a szervermodul már nem támogatja. Válassz támogatott műveletet; a korábbi értéket nem alakítottuk át."},
 r11_cursor_expired={"The list snapshot expired. Refresh with the current filters.","A lista pillanatképe lejárt. Frissíts az aktuális szűrőkkel."},
 r11_bot_stale={"Requires fresh, verified bot data and the matching online/offline state outside combat.","Friss, igazolt botadat és megfelelő online/offline állapot szükséges, harcon kívül."},
 r11_access_stale={"Read this account's current access before changing it.","A módosítás előtt kérdezd le ennek az accountnak az aktuális jogait."},
 r11_login_master={"Log in under my character (otherwise autonomous)","Beléptetés a karakteremhez (egyébként önállóan)"},
 r11_admin_boundary={"Login, logout, summon and revive do not add this bot to your own team or botbar.","A beléptetés, kiléptetés, idehívás és feltámasztás nem veszi fel a botot a saját csapatodba vagy a botbarra."},
 r11_access_boundary={"Grant/revoke affects only the local realm grant. Inherited access and denies remain. The server verifies operator and target security.","A megadás/visszavonás csak a helyi realm-engedélyt érinti. Az örökölt jogok és tiltások megmaradnak. Az operátor és a célpont rangját a szerver ellenőrzi."},
 r11_true={"Yes","Igen"},r11_false={"No","Nem"},r11_deny={"Local deny","Helyi tiltás"},r11_hold={"Login hold","Beléptetési tiltás"},r11_sort={"Sort","Rendezés"},r11_kind={"Bot type","Bot típusa"},
 r11_state_uncertain={"Unverified result","Nem igazolt eredmény"},r11_state_queued={"Queued","Várólistán"},r11_state_pending={"Pending","Függőben"},r11_state_running={"Running","Folyamatban"},
 r11_state_completed={"Completed","Befejeződött"},r11_state_failed={"Failed","Sikertelen"},r11_state_cancelled={"Cancelled","Törölve"},r11_state_interrupted={"Interrupted","Megszakadt"},r11_state_rejected={"Rejected","Elutasítva"},
 r11_kind_random={"Random bot","Random bot"},r11_kind_addclass={"Class bot","Class bot"},r11_kind_alt={"Alt","Alt"},r11_kind_self={"SelfBot","SelfBot"},r11_kind_legacy={"Legacy bot","Korábbi bot"},r11_kind_unassigned={"Unassigned","Nincs hozzárendelve"},r11_kind_candidate={"Candidate","Jelölt"},
 r11_botstate_offline={"Offline","Offline"},r11_botstate_online={"Online","Online"},r11_botstate_loading={"Loading","Belépés folyamatban"},r11_botstate_logging_out={"Logging out","Kilépés folyamatban"},r11_botstate_human_online={"Human client","Emberi kliens"},r11_botstate_unknown_session={"Unknown session","Ismeretlen session"}
}
for k,v in pairs(more) do ns.RT.messages.enUS[k]=v[1];ns.RT.messages.huHU[k]=v[2] end
