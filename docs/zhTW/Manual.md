# Mortoize's Realm Tools · zhTW

## 開始使用

Realm Tools 0.4.0-alpha4 為 WotLK3.3.5a/12340 提供精簡 ElvUI 工作區。以 /mrealm 或藍金色小地圖圖示開啟，右鍵開啟設定。登入時自動檢查一次連線與模組。GM mode 直接傳送 .gm on/off，由伺服器確認勾選。Apply/OK 不需二次確認即可執行。現有角色名稱手動輸入，新角色 Class 使用下拉選單。

## GM功能

目錄涵蓋714條已審查原生命令：665條Core和44條模組註冊。提供分類、搜尋、收藏及型別化表單。Item搜尋須手動觸發；快取不完整仍可使用ID/連結。依賴選取目標的操作會在傳送前檢查身分。專業等級使用88個已驗證Spell：先選擇並學習等級，再另外設定current/max。配方、all-crafts及unlearn分開；Riding上限300。金錢使用Gold/Silver/Copper增減。伺服器上限缺陷會阻止直接加錢給其他角色及危險的自身邊界操作；可改用郵件。權限及業務規則由伺服器決定。 SELF 透過原版安全按鈕選取自己，以現有 guid 指令確認伺服器目標後只發送一次原指令。執行期間請勿切換目標；恢復上一個目標須另行點擊。不需修改伺服器，僅限脫戰使用。

## Playerbots與隊伍

Playerbots分為控制、名單、組隊、進階、InspectData/GearLens、邀請及世界機器人/account檢視。Party 5/Raid 10/Raid 25有6種可編輯角色框架，現有成員計入人數。檢查Class配額、角色及預定Spec；每次addclass都等待相符GUID/Class和新原生名單。計畫不代表實戰就緒。選用FastForward只準備新招募機器人，逐一等待完成。Stop/timeout不重複修改；未確定招募可在正常reload後核查。InspectData負責inspect/快取，GearLens分別計算GS/GLS，選用RaidCooldowns負責邀請。缺少元件時不接管。部分世界機器人結果只出現在伺服器日誌。

## FastForward

FastForward 0.4.0-alpha4: FastForward：輸入既有角色名或選擇自己，設定 Level、裝備與 Spec 後 Apply。Class 在本機或自動解析，Spec 決定職責；Preview 可選。新角色需填帳號、Class/Spec 並 Prepare；角色由你建立，首次符合條件的登入開始準備。預約永久有效，不會到期。伺服器任務清單可按帳號、角色、Class、狀態及來源篩選，每頁20筆，手動重新整理並進入獨立詳情。Status 顯示修訂、嘗試次數、使用狀態、缺失目標與 UTC 時間。歷史紀錄獨立分頁並標示不完整舊紀錄。只有最新伺服器旗標允許的 Cancel/Retry/Restore 才可使用，權限由伺服器判斷。每項操作使用唯一 operationID；逾時僅查詢 Status，不重送修改。舊到期預約需明確 Restore。本機追蹤獨立，最多32筆；Forget 只刪除本機追蹤。新機器人內部 Preview/GUID 檢查保留。

## Dungeon Master與模組

Dungeon Master區分玩家傳送/目前NPC對話與GM管理。In/Out保留遠征，Leave依伺服器規則請求結束。建立遠征、選擇難度及查看統計前須與NPC交談。插件只對相同NPC GUID及未改變的選單傳送一次明確檢閱的選項。全域Status不是個人狀態。Inspect需要sessionID；Gear檢查指定線上角色。觀察到的活動遠征在暫時離開後仍會阻止組隊，結束後請再次與NPC交談。Instance Tools只跟隨已開啟的Reset/VoA選單與原生價格、限制。Treasure提供5條真實命令。

## 資料與復原

角色設定與本插件 account FF 日誌（最多32筆）分開儲存。account 名稱、原始命令/回覆與100筆歷史僅留在 RAM。保留未來版本結構與衝突記錄。正常 reload/logout 儲存，當機可能遺失未儲存內容。Stop 無法撤回已傳送操作。私人結果60秒或關閉後清除。不修改其他 SavedVariables。原生介面、combat 與實際角色結果需另外驗收。
