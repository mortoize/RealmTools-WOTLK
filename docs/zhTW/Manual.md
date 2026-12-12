# Mortoize's Realm Tools · zhTW

## 開始使用

Mortoize's Realm Tools 0.3.0-alpha4：適用於原版 WotLK 3.3.5a/12340 的 900 x 560 ElvUI 精簡工作視窗。/mrealm 或左鍵點擊小地圖圖示可開啟上次頁面，不傳送請求；右鍵開啟 ElvUI 設定。GM mode 核取方塊傳送 .gm on/off，只在伺服器成功執行後變更勾選狀態，不授予帳號權限。/mrealm gm 可單獨開啟工具。連線按鈕檢查伺服器和模組；檢查後需重新執行被阻止的操作。Result 顯示伺服器回應和錯誤。頂端選擇模組，左側選擇工作。需要時才顯示目標列；現有名稱手動輸入，新角色 Class 從清單選擇。More -> Modules 手動偵測模組。/mrealm botbar 只控制明確勾選的隊伍機器人。/mrealm help 開啟手冊；history/stop 仍可使用。實際顯示、游標、戰鬥和效能驗收獨立進行。

## GM功能

目錄涵蓋709條已審查原生命令：665條Core和44條模組註冊。提供分類、搜尋、收藏及型別化表單。Item搜尋須手動觸發；快取不完整仍可使用ID/連結。依賴選取目標的操作會在傳送前檢查身分。專業等級使用88個已驗證Spell：先選擇並學習等級，再另外設定current/max。配方、all-crafts及unlearn分開；Riding上限300。金錢使用Gold/Silver/Copper增減。伺服器上限缺陷會阻止直接加錢給其他角色及危險的自身邊界操作；可改用郵件。權限及業務規則由伺服器決定。

## Playerbots與隊伍

Playerbots分為控制、名單、組隊、進階、InspectData/GearLens、邀請及世界機器人/account檢視。Party 5/Raid 10/Raid 25有6種可編輯角色框架，現有成員計入人數。檢查Class配額、角色及預定Spec；每次addclass都等待相符GUID/Class和新原生名單。計畫不代表實戰就緒。選用FastForward只準備新招募機器人，逐一等待完成。Stop/timeout不重複修改；未確定招募可在正常reload後核查。InspectData負責inspect/快取，GearLens分別計算GS/GLS，選用RaidCooldowns負責邀請。缺少元件時不接管。部分世界機器人結果只出現在伺服器日誌。

## FastForward

FastForward 0.3.0-alpha4 支援既有角色的預覽和 Apply、新角色預約、Status 與 Cancel。先查詢 Specs，再選擇伺服器提供的角色職責/Spec 組合。Apply 需要不超過 30 秒且設定一致的預覽。新角色模式下輸入帳號名、從清單選擇 Class 後預約（需要 Administrator 權限）。角色由你自行建立，首次登入時開始準備；此前無法完整預覽裝備。伺服器接受 Apply 時會重新產生方案；雜湊變化僅在接受後提示。請求 ID 會在重載後保留。Status 手動查詢，逾時不會自動重試。Cancel 只適用於最近確認的 queued/reserved 工作。刪除本機紀錄不會取消伺服器工作。帳號名和完整回應不會儲存。 結構化預覽顯示裝備、Talents、強化及原生cap目標。可見時鐘追蹤30秒有效期，修改欄位需要新的相符預覽。Cap不證明機器人AI就緒。

## Dungeon Master與模組

Dungeon Master區分玩家傳送/目前NPC對話與GM管理。In/Out保留遠征，Leave依伺服器規則請求結束。建立遠征、選擇難度及查看統計前須與NPC交談。插件只對相同NPC GUID及未改變的選單傳送一次明確檢閱的選項。全域Status不是個人狀態。Inspect需要sessionID；Gear檢查指定線上角色。觀察到的活動遠征在暫時離開後仍會阻止組隊，結束後請再次與NPC交談。Instance Tools只跟隨已開啟的Reset/VoA選單與原生價格、限制。Treasure提供5條真實命令。

## 資料與復原

同時僅有一條有限原生請求。處理器成功不證明世界效果；timeout不自動重試。Stop不撤銷已接受的伺服器工作。角色設定保存收藏、視窗、最多32條FF紀錄及一個組隊復原紀錄；草稿、回應與100條歷史只在RAM中。秘密輸入被遮蔽，私密回應於60秒或關閉後清除，不進入一般匯出。WoW正常儲存前當機可能遺失復原資料。舊inspect、部分回覆與stat cap不是encounter就緒證明。保留原生資料所有權及其他插件SavedVariables。
