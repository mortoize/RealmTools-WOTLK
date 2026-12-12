-- Generated from Development/guide-source.json.
local _,ns=...
local guides={
["enUS"]={
["start"]="Install Mortoizes_RealmTools next to ElvUI in Interface/AddOns. Original WotLK 3.3.5a, build 12340 is required. Open /mrealm, then explicitly check the server modules. Opening the window sends no server request. /mrealm stop cancels only unsent requests.",
["gm"]="Enter an exact character name. Selected-target actions additionally require that same player to be selected in the game. Search Items by name using Enter or Search, or enter an Item ID/link. Give and remove are separate operations. Level setting differs from Level change. Talent points set the free pool. Profession all-recipes teaches ranks and recipes; Set Skill alone does not. Review each modification before sending.",
["bots"]="Playerbots provides a native roster request, addition by name or Class, removal and explicit Follow/Stay/Attack whispers. A whisper requires a recently observed bot in the current group; sending is not acknowledgement. Party 5, Raid 10 and Raid 25 previews include your role. Alpha1 does not automatically build the group or infer existing members' Specs.",
["ff"]="FastForward alpha1 supports profiles, specs, existing-character preview and job status. Press Specs for the exact character first. Class is read-only; choose the paired server role/Spec from the dropdown. Preview is read-only and its complete raw response is available in ElvUI configuration. Apply and new-character reservation require the later structured job lifecycle; they are not executable in alpha1.",
["dm"]="Dungeon Master Return and Temporary Exit use dm in/out for your current expedition. Exit preserves the run. End Expedition ends the whole run and can wait for loot/rewards. GM travel uses the entered online name. Session inspection/end require an explicit Session ID. Native server permissions decide every request.",
["limits"]="This local alpha has not passed native game, combat, font/caret or performance acceptance. A completed transport handler is not proof of the requested game result. Timeouts are uncertain and are never automatically retried. Money grants are limited to a selected self target below the native cap; other-player grants and the faulty cap boundary are blocked. Only HU/EN operating text is translated; other UI languages fall back to English. Manuals are available in ten languages. Settings belong only to this addon and character.",
},
["huHU"]={
["start"]="A Mortoizes_RealmTools mappát az ElvUI mellé, az Interface/AddOns alá másold. Eredeti WotLK 3.3.5a, build 12340 szükséges. Megnyitás: /mrealm, majd kézzel indítsd a szervermodulok ellenőrzését. Az ablaknyitás nem küld szerverkérést. A /mrealm stop csak az el nem küldött kéréseket állítja le.",
["gm"]="Pontos karakternévvel dolgozz. A kijelölést használó művelethez a játékban is ugyanazt a playert kell kijelölni. Item névkeresés Enterrel vagy Kereséssel indul; ID/link is beírható. Az adás és elvétel külön művelet. A Level beállítása és módosítása eltér. A Talent-pontparancs a szabad keretet állítja. A Profession minden-recept művelete rangokat és recepteket tanít; a Skill beállítása önmagában nem. Módosítás előtt nézd át a célt és a parancsot.",
["bots"]="Playerbots: natív névsorlekérés, hozzáadás név vagy Class szerint, eltávolítás és kézi Follow/Stay/Attack whisper. Whisperhez frissen megfigyelt, jelenleg csapatban levő bot kell; az elküldés nem nyugta. A Party 5 / Raid 10 / Raid 25 előnézet saját szerepeddel számol. Az alpha1 nem építi fel automatikusan a csapatot, és nem találja ki a meglévő tagok Specjét.",
["ff"]="FastForward alpha1: profiles, specs, meglévő karakter előnézete és job állapot. Előbb kérdezd le a pontos karakter Spec-jeit. A Class csak olvasható; a szerver által adott szerep/Spec párt válaszd a lenyílóból. Az előnézet nem módosít; a teljes nyers válasz az ElvUI konfigurációjában olvasható. Az apply és az új karakter foglalása a következő strukturált job-életciklus része, az alpha1-ben nem végrehajtható.",
["dm"]="Dungeon Master: a visszatérés és az ideiglenes kilépés a saját aktuális expedíció dm in/out útja. A kijutás megőrzi a futamot. A lezárás az egész futamot érinti, loot/jutalom miatt késhet. A GM travel a beírt online névre hat. Vizsgálathoz és sessionlezáráshoz explicit Session ID kell. Minden kérés jogáról a szerver dönt.",
["limits"]="A helyi alpha natív játékbeli, combat-, font/caret- és performancia-elfogadása még hátravan. A transporthandler lezárása nem bizonyít játékbeli eredményt. Timeoutnál az eredmény bizonytalan, nincs automatikus ismétlés. Pénzadás csak kijelölt saját karakternek, a natív plafon alatt engedett; más playernek adás és a hibás határág tiltott. A kezelőszöveg HU/EN; más UI-nyelv angolra esik vissza. A kézikönyv tíz nyelven elérhető. Csak az addon saját, karakterhelyi beállításait tároljuk.",
},
["deDE"]={
["start"]="Installiere Mortoizes_RealmTools neben ElvUI unter Interface/AddOns. Benötigt wird WotLK 3.3.5a, Build 12340. Öffne /mrealm und prüfe die Servermodule manuell. Das Öffnen sendet keine Anfrage. /mrealm stop beendet nur ungesendete Anfragen.",
["gm"]="Gib den genauen Charakternamen ein. Bei zielabhängigen Aktionen muss derselbe Spieler im Spiel ausgewählt sein. Suche Items mit Enter oder Suche, oder verwende ID/Link. Geben und Entfernen sind getrennt. Level setzen ist keine Leveländerung. Talentpunkte setzen den freien Vorrat. Alle Profession-Rezepte lernen auch Ränge; Set Skill allein tut das nicht. Prüfe jede Änderung.",
["bots"]="Playerbots bietet Liste, Hinzufügen nach Name oder Class, Entfernen und manuelle Follow/Stay/Attack-Flüsternachrichten. Nur kürzlich erkannte Gruppenbots sind zulässig. Party 5, Raid 10 und Raid 25 berücksichtigen deine Rolle. Alpha1 erstellt keine Gruppe automatisch.",
["ff"]="FastForward alpha1 bietet profiles, specs, Vorschau eines bestehenden Charakters und Jobstatus. Verwende den Server-Spec-Token und die passende Rolle. Apply und Reservierungen sind noch nicht ausführbar. Vollständige Antworten stehen in der ElvUI-Konfiguration.",
["dm"]="Dungeon Master in/out betreffen die aktuelle Expedition. Out erhält den Lauf. Leave beendet den gesamten Lauf und kann auf Beute warten. GM travel verwendet einen Onlinenamen. Inspect und End benötigen eine Session ID. Der Server prüft die Rechte.",
["limits"]="Lokale Alpha ohne native Spiel-, Combat-, Schrift- oder Leistungsmessung. Ein abgeschlossener Handler beweist keine Änderung im Spiel. Timeouts bleiben ungewiss; keine automatische Wiederholung. Geldvergabe nur an den ausgewählten eigenen Charakter unterhalb des Limits. Bedienungstexte sind HU/EN; andere Sprachen nutzen Englisch. Nur eigene charakterbezogene Einstellungen werden gespeichert.",
},
["frFR"]={
["start"]="Installez Mortoizes_RealmTools à côté d’ElvUI dans Interface/AddOns. WotLK 3.3.5a, build 12340 est requis. Ouvrez /mrealm puis vérifiez les modules manuellement. Ouvrir la fenêtre n’envoie rien. /mrealm stop annule seulement les requêtes non envoyées.",
["gm"]="Saisissez le nom exact. Les actions sur la sélection exigent le même joueur ciblé dans le jeu. Cherchez les Items avec Entrée ou Recherche, ou utilisez ID/lien. Donner et retirer sont distincts. Fixer un Level diffère d’une variation. Les points Talent définissent la réserve libre. Tous les rangs et recettes constituent une action séparée de Set Skill. Vérifiez toute modification.",
["bots"]="Playerbots propose liste, ajout par nom ou Class, retrait et whispers Follow/Stay/Attack manuels. Le bot doit avoir été observé récemment dans le groupe. Les aperçus Party 5, Raid 10 et Raid 25 incluent votre rôle. Aucun groupe automatique dans alpha1.",
["ff"]="FastForward alpha1 propose profiles, specs, aperçu d’un personnage existant et état des jobs. Utilisez le token Spec du serveur et son rôle. Apply et les réservations ne sont pas exécutables. La réponse complète se lit dans la configuration ElvUI.",
["dm"]="Dungeon Master in/out concernent votre expédition actuelle. Out conserve la partie. Leave ferme toute la partie et peut attendre le loot. GM travel utilise un nom en ligne. Inspect/end exigent une Session ID. Le serveur vérifie les droits.",
["limits"]="Alpha locale sans validation native du jeu, combat, curseur ou performances. La fin du handler ne prouve pas le résultat en jeu. Les timeouts restent incertains, sans répétition automatique. L’ajout d’argent est limité à votre personnage sélectionné sous le plafond. Interface HU/EN, sinon anglais. Seuls les réglages propres au personnage sont enregistrés.",
},
["esES"]={
["start"]="Instala Mortoizes_RealmTools junto a ElvUI en Interface/AddOns. Requiere WotLK 3.3.5a, build 12340. Abre /mrealm y comprueba los módulos manualmente. Abrir la ventana no envía consultas. /mrealm stop cancela solo las pendientes de envío.",
["gm"]="Introduce el nombre exacto. Las acciones sobre el objetivo requieren seleccionar al mismo jugador en el juego. Busca Items con Intro o Buscar, o utiliza ID/enlace. Dar y retirar son acciones distintas. Fijar Level no es modificarlo por una diferencia. Los puntos Talent fijan la reserva libre. Todos los rangos y recetas son distintos de Set Skill. Revisa cada modificación.",
["bots"]="Playerbots ofrece lista, añadir por nombre o Class, retirar y whispers manuales Follow/Stay/Attack. Requiere un bot observado recientemente en el grupo. Party 5, Raid 10 y Raid 25 incluyen tu función. Alpha1 no crea grupos automáticamente.",
["ff"]="FastForward alpha1 ofrece profiles, specs, vista previa del personaje existente y estado del job. Usa el token Spec y su función del servidor. Apply y las reservas aún no se ejecutan. La respuesta completa está en la configuración de ElvUI.",
["dm"]="Dungeon Master in/out afectan a tu expedición actual. Out conserva la partida. Leave termina toda la partida y puede esperar al loot. GM travel usa un nombre conectado. Inspect/end requieren Session ID. El servidor comprueba los permisos.",
["limits"]="Alpha local sin aceptación nativa de juego, combate, fuentes o rendimiento. Un handler terminado no confirma el resultado del juego. Los timeouts son inciertos y no se repiten automáticamente. Dar dinero solo al propio personaje seleccionado y bajo el límite. Interfaz HU/EN; otros idiomas usan inglés. Solo se guardan ajustes propios por personaje.",
},
["esMX"]={
["start"]="Instala Mortoizes_RealmTools junto a ElvUI en Interface/AddOns. Requiere WotLK 3.3.5a, build 12340. Abre /mrealm y verifica los módulos manualmente. Abrir la ventana no envía solicitudes. /mrealm stop cancela solo las que no se enviaron.",
["gm"]="Escribe el nombre exacto. Las acciones con objetivo requieren seleccionar al mismo jugador en el juego. Busca Items con Intro o Buscar, o usa ID/enlace. Entregar y quitar son acciones distintas. Fijar Level difiere de cambiarlo por una cantidad. Los puntos Talent fijan la reserva libre. Todos los rangos y recetas son diferentes de Set Skill. Revisa cada cambio.",
["bots"]="Playerbots permite consultar la lista, añadir por nombre o Class, quitar y mandar Follow/Stay/Attack manualmente. Requiere un bot observado recientemente dentro del grupo. Party 5, Raid 10 y Raid 25 incluyen tu rol. Alpha1 no arma grupos automáticamente.",
["ff"]="FastForward alpha1 permite profiles, specs, vista previa de un personaje existente y estado del job. Usa el token Spec y rol del servidor. Apply y las reservas aún no se ejecutan. La respuesta completa aparece en la configuración de ElvUI.",
["dm"]="Dungeon Master in/out afectan tu expedición actual. Out mantiene la partida. Leave termina toda la partida y puede esperar el loot. GM travel usa un nombre conectado. Inspect/end requieren Session ID. El servidor valida los permisos.",
["limits"]="Alpha local sin validación nativa del juego, combate, fuentes ni rendimiento. Terminar el handler no prueba el resultado dentro del juego. Los timeouts son inciertos, sin reintento automático. Entregar dinero solo al propio personaje seleccionado, debajo del límite. Interfaz HU/EN; los demás idiomas usan inglés. Solo se guardan configuraciones propias por personaje.",
},
["ruRU"]={
["start"]="Установите Mortoizes_RealmTools рядом с ElvUI в Interface/AddOns. Требуется WotLK 3.3.5a, сборка 12340. Откройте /mrealm и вручную проверьте модули. Открытие окна не отправляет запросов. /mrealm stop отменяет только неотправленные запросы.",
["gm"]="Введите точное имя персонажа. Для действий по выбранной цели тот же игрок должен быть выбран в игре. Ищите Items кнопкой или Enter, либо используйте ID/ссылку. Выдача и удаление разделены. Установка Level отличается от изменения на величину. Talent points задаёт свободный запас. Обучение всем рангам и рецептам отличается от Set Skill. Проверяйте изменение перед отправкой.",
["bots"]="Playerbots: список, добавление по имени или Class, удаление и ручные Follow/Stay/Attack. Нужен недавно обнаруженный бот в текущей группе. Party 5, Raid 10 и Raid 25 учитывают вашу роль. Автоматической сборки группы в alpha1 нет.",
["ff"]="FastForward alpha1 поддерживает profiles, specs, предварительный просмотр существующего персонажа и статус задания. Используйте серверный токен Spec и соответствующую роль. Apply и резервирование пока недоступны. Полный ответ находится в настройках ElvUI.",
["dm"]="Dungeon Master in/out относятся к текущей экспедиции. Out сохраняет прохождение. Leave завершает всё прохождение и может ожидать loot. GM travel использует имя онлайн-персонажа. Inspect/end требуют Session ID. Права проверяет сервер.",
["limits"]="Локальная alpha без проверки в настоящем клиенте, бою, шрифтах и замерах производительности. Завершение handler не доказывает результат в игре. Timeout означает неопределённость, автоматического повтора нет. Выдача денег только выбранному собственному персонажу ниже лимита. Интерфейс HU/EN, остальные языки используют английский. Сохраняются только собственные настройки персонажа.",
},
["koKR"]={
["start"]="Interface/AddOns에서 ElvUI 옆에 Mortoizes_RealmTools를 설치하세요. WotLK 3.3.5a 빌드 12340이 필요합니다. /mrealm을 열고 서버 모듈을 직접 확인하세요. 창을 열기만 하면 요청을 보내지 않습니다. /mrealm stop은 아직 보내지 않은 요청만 취소합니다.",
["gm"]="정확한 캐릭터 이름을 입력하세요. 선택 대상 작업은 게임에서도 같은 플레이어를 선택해야 합니다. Enter나 검색 버튼으로 Item을 검색하거나 ID/링크를 입력하세요. 지급과 제거는 별개입니다. Level 설정과 증감은 다릅니다. Talent points는 남은 점수를 설정합니다. 모든 등급과 조제법 학습은 Set Skill과 다릅니다. 변경 전에 내용을 검토하세요.",
["bots"]="Playerbots는 목록, 이름/Class 추가, 제거와 수동 Follow/Stay/Attack을 제공합니다. 최근 확인된 현재 그룹 봇만 whisper 대상으로 사용할 수 있습니다. Party 5, Raid 10, Raid 25 미리보기는 자신의 역할을 포함합니다. alpha1은 그룹을 자동 구성하지 않습니다.",
["ff"]="FastForward alpha1은 profiles, specs, 기존 캐릭터 미리보기와 작업 상태를 제공합니다. 서버 Spec 토큰과 해당 역할을 사용하세요. Apply와 예약은 아직 실행할 수 없습니다. 전체 응답은 ElvUI 설정에서 확인하세요.",
["dm"]="Dungeon Master in/out은 현재 원정에 적용됩니다. Out은 진행을 유지합니다. Leave는 전체 진행을 종료하며 loot을 기다릴 수 있습니다. GM travel에는 온라인 캐릭터 이름이 필요합니다. Inspect/end는 Session ID가 필요합니다. 권한은 서버가 판단합니다.",
["limits"]="실제 게임, 전투, 글꼴 및 성능 검증 전인 로컬 alpha입니다. handler 완료는 게임 결과를 보증하지 않습니다. Timeout은 불확실한 상태이며 자동 재시도하지 않습니다. 돈 지급은 한도 미만의 선택된 자신의 캐릭터로 제한됩니다. 조작 UI는 HU/EN이며 다른 언어는 영어로 표시됩니다. 이 애드온의 캐릭터별 설정만 저장합니다.",
},
["zhCN"]={
["start"]="将 Mortoizes_RealmTools 安装到 Interface/AddOns，与 ElvUI 并列。需要原版 WotLK 3.3.5a，版本 12340。使用 /mrealm 打开窗口，再手动检查服务器模块。打开窗口本身不会发送请求。/mrealm stop 只取消尚未发送的请求。",
["gm"]="输入准确的角色名。依赖选中目标的操作要求在游戏中选中同一玩家。按 Enter 或搜索按钮查找 Item，也可输入 ID/链接。发放与移除是独立操作。设置 Level 与增减不同。Talent points 设置剩余点数。学习全部等级和配方不同于 Set Skill。发送修改前请检查内容。",
["bots"]="Playerbots 支持列表、按姓名或 Class 添加、移除及手动 Follow/Stay/Attack。发送 whisper 需要最近确认且仍在队伍中的 bot。Party 5、Raid 10、Raid 25 预览包含你的职责。alpha1 不会自动组队。",
["ff"]="FastForward alpha1 支持 profiles、specs、现有角色预览及任务状态。使用服务器 Spec 标识和对应职责。Apply 和预约暂不可执行。完整响应可在 ElvUI 设置中查看。",
["dm"]="Dungeon Master in/out 用于当前远征。Out 保留进度。Leave 结束整个进程，可能等待 loot。GM travel 使用在线角色名。Inspect/end 需要 Session ID。权限由服务器判断。",
["limits"]="这是尚未通过真实客户端、战斗、字体或性能验证的本地 alpha。handler 完成不代表游戏结果已确认。Timeout 表示结果不确定，不会自动重试。金币发放仅允许选中的自己角色且低于上限。操作界面为 HU/EN，其它语言回退到英语。只保存本插件的角色设置。",
},
["zhTW"]={
["start"]="將 Mortoizes_RealmTools 安裝至 Interface/AddOns，與 ElvUI 並列。需要原版 WotLK 3.3.5a，版本 12340。使用 /mrealm 開啟視窗，再手動檢查伺服器模組。開啟視窗本身不會送出請求。/mrealm stop 僅取消尚未送出的請求。",
["gm"]="輸入正確角色名稱。依賴選取目標的操作要求在遊戲中選取相同玩家。按 Enter 或搜尋按鈕查找 Item，也可輸入 ID/連結。發放與移除是不同操作。設定 Level 與增減不同。Talent points 設定剩餘點數。學習全部等級與配方不同於 Set Skill。送出變更前請檢查內容。",
["bots"]="Playerbots 支援名單、依姓名或 Class 新增、移除及手動 Follow/Stay/Attack。發送 whisper 需要最近確認且仍在隊伍中的 bot。Party 5、Raid 10、Raid 25 預覽包含自己的職責。alpha1 不會自動組隊。",
["ff"]="FastForward alpha1 支援 profiles、specs、現有角色預覽及工作狀態。請使用伺服器 Spec 代碼及相應職責。Apply 與預約目前不能執行。完整回應可在 ElvUI 設定中查看。",
["dm"]="Dungeon Master in/out 用於目前遠征。Out 保留進度。Leave 結束整個進程，可能等待 loot。GM travel 使用在線角色名稱。Inspect/end 需要 Session ID。權限由伺服器判斷。",
["limits"]="這是尚未通過實際客戶端、戰鬥、字型或效能驗證的本機 alpha。handler 完成不代表遊戲結果已確認。Timeout 表示結果不確定，不會自動重試。金幣發放僅限選取的自己角色且低於上限。操作介面為 HU/EN，其它語言使用英文。僅儲存本插件的角色設定。",
},
}
function ns.RT:Manual(chapter,query)
 local lang=self.db.language; if lang=="auto" then lang=GetLocale() end; if lang=="enGB" then lang="enUS" end
 local guide=guides[lang] or guides.enUS; local text=guide[chapter or "start"] or guide.start
 if query and query~="" then local found={}; for _,key in ipairs({"start","gm","bots","ff","dm","limits"}) do if guide[key]:lower():find(query:lower(),1,true) then found[#found+1]=key.."\n"..guide[key] end end; text=table.concat(found,"\n\n") end
 return text
end
