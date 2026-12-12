# Mortoize's Realm Tools · zhTW

## start

將 Mortoizes_RealmTools 安裝至 Interface/AddOns，與 ElvUI 並列。需要原版 WotLK 3.3.5a，版本 12340。使用 /mrealm 開啟視窗，再手動檢查伺服器模組。開啟視窗本身不會送出請求。/mrealm stop 僅取消尚未送出的請求。

## gm

輸入正確角色名稱。依賴選取目標的操作要求在遊戲中選取相同玩家。按 Enter 或搜尋按鈕查找 Item，也可輸入 ID/連結。發放與移除是不同操作。設定 Level 與增減不同。Talent points 設定剩餘點數。學習全部等級與配方不同於 Set Skill。送出變更前請檢查內容。

## bots

Playerbots 支援名單、依姓名或 Class 新增、移除及手動 Follow/Stay/Attack。發送 whisper 需要最近確認且仍在隊伍中的 bot。Party 5、Raid 10、Raid 25 預覽包含自己的職責。alpha2 不會自動組隊。

## ff

FastForward alpha2 支援既有角色的預覽和 Apply、新角色預約、Status 與 Cancel。先查詢 Specs，再選擇伺服器提供的角色職責/Spec 組合。Apply 需要不超過 30 秒且設定一致的預覽。新角色模式下輸入帳號名、從清單選擇 Class 後預約（需要 Administrator 權限）。角色由你自行建立，首次登入時開始準備；此前無法完整預覽裝備。伺服器接受 Apply 時會重新產生方案；雜湊變化僅在接受後提示。請求 ID 會在重載後保留。Status 手動查詢，逾時不會自動重試。Cancel 只適用於最近確認的 queued/reserved 工作。刪除本機紀錄不會取消伺服器工作。帳號名和完整回應不會儲存。

## dm

Dungeon Master in/out 用於目前遠征。Out 保留進度。Leave 結束整個進程，可能等待 loot。GM travel 使用在線角色名稱。Inspect/end 需要 Session ID。權限由伺服器判斷。

## limits

這是尚未通過實際客戶端、戰鬥、字型或效能驗證的本機 alpha。handler 完成不代表遊戲結果已確認。Timeout 表示結果不確定，不會自動重試。金幣發放僅限選取的自己角色且低於上限。操作介面為 HU/EN，其它語言使用英文。僅儲存本插件的角色設定。
