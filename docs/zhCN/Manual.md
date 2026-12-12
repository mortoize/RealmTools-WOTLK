# Mortoize's Realm Tools · zhCN

## 开始使用

Mortoize's Realm Tools 0.3.0-alpha4：适用于原版 WotLK 3.3.5a/12340 的 900 x 560 ElvUI 紧凑工作窗口。/mrealm 或左键点击小地图图标可打开上次页面，不发送请求；右键打开 ElvUI 设置。GM mode 复选框发送 .gm on/off，仅在服务器成功执行后更改勾选状态，不授予账号权限。/mrealm gm 可单独打开工具。连接按钮检查服务器和模块；检查后需重新发起被阻止的操作。Result 显示服务器响应和错误。顶部选择模块，左侧选择任务。仅在需要时显示目标栏；已有名字手动输入，新角色 Class 从列表选择。More -> Modules 手动检测模块。/mrealm botbar 只控制明确勾选的队伍机器人。/mrealm help 打开手册；history/stop 仍可用。实际显示、光标、战斗和性能验收独立进行。

## GM功能

目录覆盖709条已审查原生命令：665条Core和44条模块注册。提供分类、搜索、收藏及类型化表单。Item搜索需手动触发；缓存不全时仍可使用ID/链接。依赖选中目标的操作在发送前检查身份。专业等级使用88个已验证Spell：先选择并学习等级，再单独设置current/max。配方、all-crafts与unlearn分开；Riding上限300。金钱采用Gold/Silver/Copper增减。服务器上限缺陷使向其他角色直接加钱及危险的自身边界操作被阻止；可改用邮件。权限和业务规则由服务器决定。

## Playerbots与队伍

Playerbots分为控制、名单、组队、高级、InspectData/GearLens、邀请及世界机器人/account视图。Party 5/Raid 10/Raid 25有6种可编辑角色框架，现有成员计入人数。检查Class配额、角色和计划Spec；每次addclass都等待匹配GUID/Class及新原生名单。计划不代表实战就绪。可选FastForward只准备新招募机器人并逐一等待完成。Stop/timeout不重复修改；未确定招募可在正常reload后核查。InspectData负责inspect/缓存，GearLens分别计算GS/GLS，可选RaidCooldowns负责邀请。缺少组件时不接管。部分世界机器人结果仅在服务器日志中出现。

## FastForward

FastForward 0.3.0-alpha4 支持已有角色的预览和 Apply、新角色预约、Status 和 Cancel。先查询 Specs，再选择服务器提供的角色职责/Spec 组合。Apply 需要不超过 30 秒且配置一致的预览。新角色模式下输入账号名、从列表选择 Class 后预约（需要 Administrator 权限）。角色由你自行创建，首次登录时开始准备；此前无法完整预览装备。服务器接受 Apply 时会重新生成方案；哈希变化仅在接受后提示。请求 ID 会在重载后保留。Status 手动查询，超时不会自动重试。Cancel 只适用于最近确认的 queued/reserved 任务。删除本地记录不会取消服务器任务。账号名和完整响应不会保存。 结构化预览显示装备、Talents、强化及原生cap目标。可见时钟跟踪30秒有效期，修改字段需新的匹配预览。Cap不证明机器人AI就绪。

## Dungeon Master与模块

Dungeon Master区分玩家传送/当前NPC对话与GM管理。In/Out保留远征，Leave按服务器规则请求结束。创建远征、选择难度及查看统计前需与NPC交谈。插件只在相同NPC GUID及未变菜单上发送一次明确审阅的选项。全局Status不是个人状态。Inspect需要sessionID；Gear检查指定在线角色。已观察到的活动远征在暂时离开后仍会阻止组队，结束后请再次与NPC交谈。Instance Tools仅跟随已打开的Reset/VoA菜单及原生价格、限制。Treasure提供5条真实命令。

## 数据与恢复

同一时间只有一条有限原生请求。处理器成功不证明世界效果；timeout不自动重试。Stop不撤销已接受的服务器任务。角色设置保存收藏、窗口、最多32条FF记录及一个组队恢复记录；草稿、响应与100条历史仅在RAM中。秘密输入被遮蔽，私密响应在60秒或关闭后清除，不进入普通导出。WoW正常保存前崩溃可能丢失恢复数据。旧inspect、部分回复和stat cap不是encounter就绪证明。保留原生数据所有权及其他插件SavedVariables。
