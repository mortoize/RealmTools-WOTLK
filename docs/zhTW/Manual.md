# Mortoize's Realm Tools · zhTW

## 開始使用

Realm Tools 0.8.0-RC2 為 WotLK3.3.5a/12340 提供精簡 ElvUI 工作區。以 /mrealm 或藍金色小地圖圖示開啟，右鍵開啟設定。登入時自動檢查一次連線與模組。GM mode 直接傳送 .gm on/off，由伺服器確認勾選。Apply/OK 不需二次確認即可執行。現有角色名稱手動輸入，新角色 Class 使用下拉選單。 模組與工具依伺服器權限自動顯示，沒有角色選擇器。關閉GM模式不會移除帳號權限。

權限過期後透過唯讀請求更新，並保留已開啟的表單。PB/DM 模組初始化期間，只在視窗開啟時最多重試三次；關閉視窗或按下 Stop 會停止重試。模組診斷僅包含狀態代碼和觀測資料的經過時間。

## GM功能

714條已審查原生命令：本機搜尋、表單、收藏和說明；提供Item、Level/Talent及受保護的金錢工具。專業設定結合等級、目前/最大Skill及預設開啟的trainer配方。先選擇已驗證的伺服器目錄。1477個Spell依專業按需載入；未知先決條件將略過，無法讀取其他玩家的Spellbook。這是GM教學。全部配方+最大Skill是獨立原生操作，也包含有效的Quest/drop/vendor配方。Riding最高300。SELF使用原始安全硬體點擊及guid驗證。Stop、目標/表單/頁面變更、戰鬥、錯誤或timeout會停止後續步驟，保留部分結果且不重送。之前目標需另行點擊還原。禁止對自己Summon/Appear。結果視窗依內容調整，顯示實際伺服器錯誤，並依工作區隔離。權限仍由伺服器判斷。 PB/DM可查詢帳號存取權，並授予或撤銷本realm的本地許可；有效存取、本地許可與拒絕分開顯示。

## Playerbots與隊伍

Premade只有隊伍大小、一張姓名/Class/Spec列表、組隊和Stop。自動辨識你的目前Talent樹。新位置於組隊時招募；選擇既有自有機器人的Spec會立即一起改變Talent、AI和裝備。新機器人也須完成角色設定後繼續。沒有獨立角色配額或FF開關。角色右鍵選單提供相同選擇。需要隊內存活上線的自有80級機器人及InspectData API3。Reset刪除已穿裝備，須收到伺服器接受並驗證最新完整資料；可能再次選到相同物品。Stop/關閉/戰鬥/錯誤停止未傳送步驟，不重試。真人不變更。InspectData負責inspect，GearLens負責GS/GLS，RaidCooldowns負責選用邀請。World Bots開啟原生列表，不向自己傳送Who。帳號和FastForward仍獨立。

## FastForward

FastForward 0.8.0-RC2：既有名字或自己，選擇Level/裝備/Spec後Apply。新角色使用帳號/Class/Spec和Prepare；角色由你建立，首次符合條件的登入開始準備。預約不會過期。統一任務清單開啟時自動讀取所有狀態（有效期30秒），伺服器範圍篩選角色/狀態/Class/帳號/來源，每頁20列。Cancel/Retry/Restore需要時自動更新Status，再以唯一ID執行一次。Timeout不重送修改。舊過期記錄需明確Restore。保留UTC、修訂、嘗試和分頁歷程。本機最多32筆記錄；未確認請求以精確ID核對，Forget只刪除本機追蹤。新機器人保留Preview/GUID檢查。 FF Apply/查詢權限與管理員Reserve/Restore權限分開。缺少FF時Class組隊仍保留，但舊FF計畫停止。

## Dungeon Master與模組

Dungeon Master分為遠征、Roguelike、目前進度、NPC/記錄及管理。選擇隊長、Party5/Raid10/Raid25、Normal/Heroic/Mythic。已驗證靜態設定提供6個具名難度範圍、9種主題及隨機0，其他伺服器可明確輸入自訂ID。進度tier獨立上升，Affix門檻3/7/10。Status僅提供總數，不提供階段清單或設定驗證。In/Out保留進度，Leave結束自己的遠征；其他階段Inspect/End需精確ID。最後觀察不代表即時狀態。NPC/記錄需要開啟對話且GUID/選單不變。清除Cooldown影響全部線上隊友，未組隊則只影響自己。不自動切換GM。Instance Tools遵循NPC價格，Treasure提供5條命令。 DM查詢自身存取與隊伍涵蓋；在線且有資格的隊員可提供訪客存取。失去涵蓋後仍保留已獲得獎勵及離開功能。

## 資料與復原

角色設定與本插件 account FF 日誌（最多32筆）分開儲存。account 名稱、原始命令/回覆與100筆歷史僅留在 RAM。保留未來版本結構與衝突記錄。正常 reload/logout 儲存，當機可能遺失未儲存內容。Stop 無法撤回已傳送操作。私人結果60秒或關閉後清除。不修改其他 SavedVariables。原生介面、combat 與實際角色結果需另外驗收。 額外私人操作紀錄最多16筆，最長125秒內最多查詢7次。Stop/關閉只停止追蹤，不取消已接受的伺服器工作。未驗證回應不會導致重複修改。
