# Mortoize's Realm Tools · zhCN

## 开始使用

Realm Tools 0.8.0-RC1 为 WotLK3.3.5a/12340 提供紧凑的 ElvUI 工作区。用 /mrealm 或蓝金色小地图图标打开，右键打开设置。登录时自动检查一次连接和模块。GM mode 直接发送 .gm on/off，由服务器确认勾选。Apply/OK 无需二次确认即可执行。已有角色名手动输入，新角色 Class 使用下拉框。 模块和工具根据服务器权限自动显示，无角色选择器。关闭GM模式不会移除账户权限。

权限过期后通过只读请求刷新，并保留已打开的表单。PB/DM 模块初始化期间，只在窗口打开时最多重试三次；关闭窗口或点击 Stop 会停止重试。模块诊断仅包含状态代码和观测数据的时间间隔。

## GM功能

714条已审查原生命令：本地搜索、表单、收藏和帮助；提供Item、Level/Talent及受保护的金钱工具。专业设置组合等级、当前/最大Skill及默认开启的trainer配方。先选择已验证的服务器目录。1477个Spell按专业按需加载；未知前置条件将跳过，无法读取其他玩家的Spellbook。这是GM教学。全部配方+最大Skill是独立原生操作，也包含有效的Quest/drop/vendor配方。Riding最高300。SELF使用原始安全硬件点击及guid验证。Stop、目标/表单/页面变更、战斗、错误或timeout会停止后续步骤，保留部分结果且不重发。之前目标需单独点击恢复。禁止对自己Summon/Appear。结果窗口按内容调整，显示实际服务器错误，并按工作区隔离。权限仍由服务器判断。 PB/DM可查询账户访问权限，并授予或撤销本realm的本地许可；有效访问、本地许可与拒绝分别显示。

## Playerbots与队伍

Playerbots分为控制、名单、组队、高级、InspectData/GearLens、邀请及世界机器人/account视图。Party 5/Raid 10/Raid 25直接按Class/Spec/数量设置。你的角色单独占一位，读取当前Talent树；不明确时手动选择。所有推荐行都可编辑，合计立即更新。现有成员占用匹配的位置；每次addclass都等待匹配GUID/Class及新原生名单。计划不代表实战就绪。可选FastForward只准备新招募机器人并逐一等待完成。Stop/timeout不重复修改；未确定招募可在正常reload后核查。InspectData负责inspect/缓存，GearLens分别计算GS/GLS，可选RaidCooldowns负责邀请。缺少组件时不接管。部分世界机器人结果仅在服务器日志中出现。 机器人清单提供在线/离线、服务器筛选和每页20行。支持详情/AI及登录、退出、召唤、复活四项操作；排除真人客户端与未验证会话，不自动加入自己的队伍。退出必须同时确认角色与AI保存凭据。

follow 会清除旧的非战斗自主移动和旅行目标。由真人 master 管理的普通 addclass bot 现在以 follow 模式开始。stance 命令已不再支持。Playerbot 聊天 summon、core GM summon 和开放世界管理员 summon 是不同的路径。Talent build、AI 策略、装备和 raid 职责指定分别处理。

## FastForward

FastForward 0.8.0-RC1：已有名字或自己，选择Level/装备/Spec后Apply。新角色使用账号/Class/Spec和Prepare；角色由你创建，首次符合条件的登录开始准备。预约不会过期。统一任务列表打开时自动读取所有状态（有效期30秒），服务器范围筛选角色/状态/Class/账号/来源，每页20行。Cancel/Retry/Restore需要时自动刷新Status，然后以唯一ID执行一次。Timeout不重发修改。旧过期记录需明确Restore。保留UTC、修订、尝试和分页历史。本地最多32条记录；未确认请求按准确ID核对，Forget只删除本地跟踪。新机器人保留Preview/GUID检查。 FF Apply/查询权限与管理员Reserve/Restore权限分开。缺少FF时Class组队仍保留，但旧FF计划停止。

## Dungeon Master与模块

Dungeon Master分为远征、Roguelike、当前进度、NPC/记录及管理。选择队长、Party5/Raid10/Raid25、Normal/Heroic/Mythic。已验证静态配置提供6个具名难度范围、9种主题及随机0，其他服务器可明确输入自定义ID。进度tier独立上升，Affix阈值3/7/10。Status仅提供总数，不提供会话列表或配置验证。In/Out保留进度，Leave结束自己的远征；其他会话Inspect/End需准确ID。最后观察不代表实时状态。NPC/记录需要打开对话且GUID/菜单不变。清除Cooldown影响全部在线队友，未组队则只影响自己。不自动切换GM。Instance Tools遵循NPC价格，Treasure提供5条命令。 DM查询自身访问和队伍覆盖；在线且有资格的队员可提供访客访问。覆盖丢失后仍保留已获得奖励和离开功能。

## 数据与恢复

角色设置与本插件 account FF 日志（最多32条）分开保存。account 名、原始命令/回复和100条历史仅驻留 RAM。保留未来版本结构和冲突记录。正常 reload/logout 保存，崩溃可能丢失未保存内容。Stop 无法撤销已发送操作。私人结果60秒或关闭后清除。不修改其他 SavedVariables。原生界面、combat 和实际角色结果需要单独验收。 额外私有操作日志最多16条，最长125秒内最多查询7次。Stop/关闭只停止跟踪，不取消已接受的服务器工作。未验证响应不会导致重复修改。
