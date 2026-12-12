# Mortoize's Realm Tools · zhCN

## 开始使用

Realm Tools 0.4.0-alpha3 为 WotLK3.3.5a/12340 提供紧凑的 ElvUI 工作区。用 /mrealm 或蓝金色小地图图标打开，右键打开设置。登录时自动检查一次连接和模块。GM mode 直接发送 .gm on/off，由服务器确认勾选。Apply/OK 无需二次确认即可执行。已有角色名手动输入，新角色 Class 使用下拉框。

## GM功能

目录覆盖714条已审查原生命令：665条Core和44条模块注册。提供分类、搜索、收藏及类型化表单。Item搜索需手动触发；缓存不全时仍可使用ID/链接。依赖选中目标的操作在发送前检查身份。专业等级使用88个已验证Spell：先选择并学习等级，再单独设置current/max。配方、all-crafts与unlearn分开；Riding上限300。金钱采用Gold/Silver/Copper增减。服务器上限缺陷使向其他角色直接加钱及危险的自身边界操作被阻止；可改用邮件。权限和业务规则由服务器决定。 SELF 通过原版安全按钮选中自己，用现有 guid 命令确认服务器目标后仅发送一次原命令。执行期间不要切换目标；恢复上个目标需单独点击。无需修改服务器，仅限脱战使用。

## Playerbots与队伍

Playerbots分为控制、名单、组队、高级、InspectData/GearLens、邀请及世界机器人/account视图。Party 5/Raid 10/Raid 25有6种可编辑角色框架，现有成员计入人数。检查Class配额、角色和计划Spec；每次addclass都等待匹配GUID/Class及新原生名单。计划不代表实战就绪。可选FastForward只准备新招募机器人并逐一等待完成。Stop/timeout不重复修改；未确定招募可在正常reload后核查。InspectData负责inspect/缓存，GearLens分别计算GS/GLS，可选RaidCooldowns负责邀请。缺少组件时不接管。部分世界机器人结果仅在服务器日志中出现。

## FastForward

FastForward 0.4.0-alpha3: FastForward：输入已有角色名或选择自己，设置 Level、装备和 Spec 后 Apply。Class 在本地或自动解析，Spec 决定职责；Preview 可选。新角色需填写账号、Class/Spec 并 Prepare；角色由你创建，首次符合条件的登录开始准备。预约永久有效，不会到期。服务器任务列表可按账号、角色、Class、状态和来源筛选，每页20条，手动刷新并进入独立详情。Status 显示修订、尝试次数、使用状态、缺失目标及 UTC 时间。历史记录独立分页并标记不完整旧记录。只有最新服务器标志允许的 Cancel/Retry/Restore 才可用，权限由服务器判断。每项操作使用唯一 operationID；超时仅查询 Status，不重发修改。旧到期预约需明确 Restore。本地跟踪独立，最多32条；Forget 只删除本地跟踪。新机器人内部 Preview/GUID 检查保留。

## Dungeon Master与模块

Dungeon Master区分玩家传送/当前NPC对话与GM管理。In/Out保留远征，Leave按服务器规则请求结束。创建远征、选择难度及查看统计前需与NPC交谈。插件只在相同NPC GUID及未变菜单上发送一次明确审阅的选项。全局Status不是个人状态。Inspect需要sessionID；Gear检查指定在线角色。已观察到的活动远征在暂时离开后仍会阻止组队，结束后请再次与NPC交谈。Instance Tools仅跟随已打开的Reset/VoA菜单及原生价格、限制。Treasure提供5条真实命令。

## 数据与恢复

角色设置与本插件 account FF 日志（最多32条）分开保存。account 名、原始命令/回复和100条历史仅驻留 RAM。保留未来版本结构和冲突记录。正常 reload/logout 保存，崩溃可能丢失未保存内容。Stop 无法撤销已发送操作。私人结果60秒或关闭后清除。不修改其他 SavedVariables。原生界面、combat 和实际角色结果需要单独验收。
