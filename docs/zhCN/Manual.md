# Mortoize's Realm Tools · zhCN

## start

将 Mortoizes_RealmTools 安装到 Interface/AddOns，与 ElvUI 并列。需要原版 WotLK 3.3.5a，版本 12340。使用 /mrealm 打开窗口，再手动检查服务器模块。打开窗口本身不会发送请求。/mrealm stop 只取消尚未发送的请求。

## gm

输入准确的角色名。依赖选中目标的操作要求在游戏中选中同一玩家。按 Enter 或搜索按钮查找 Item，也可输入 ID/链接。发放与移除是独立操作。设置 Level 与增减不同。Talent points 设置剩余点数。学习全部等级和配方不同于 Set Skill。发送修改前请检查内容。

## bots

Playerbots 支持列表、按姓名或 Class 添加、移除及手动 Follow/Stay/Attack。发送 whisper 需要最近确认且仍在队伍中的 bot。Party 5、Raid 10、Raid 25 预览包含你的职责。alpha2 不会自动组队。

## ff

FastForward alpha2 支持已有角色的预览和 Apply、新角色预约、Status 和 Cancel。先查询 Specs，再选择服务器提供的角色职责/Spec 组合。Apply 需要不超过 30 秒且配置一致的预览。新角色模式下输入账号名、从列表选择 Class 后预约（需要 Administrator 权限）。角色由你自行创建，首次登录时开始准备；此前无法完整预览装备。服务器接受 Apply 时会重新生成方案；哈希变化仅在接受后提示。请求 ID 会在重载后保留。Status 手动查询，超时不会自动重试。Cancel 只适用于最近确认的 queued/reserved 任务。删除本地记录不会取消服务器任务。账号名和完整响应不会保存。

## dm

Dungeon Master in/out 用于当前远征。Out 保留进度。Leave 结束整个进程，可能等待 loot。GM travel 使用在线角色名。Inspect/end 需要 Session ID。权限由服务器判断。

## limits

这是尚未通过真实客户端、战斗、字体或性能验证的本地 alpha。handler 完成不代表游戏结果已确认。Timeout 表示结果不确定，不会自动重试。金币发放仅允许选中的自己角色且低于上限。操作界面为 HU/EN，其它语言回退到英语。只保存本插件的角色设置。
