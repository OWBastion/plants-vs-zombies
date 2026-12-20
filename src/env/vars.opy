#!mainFile "../main.opy"

globalvar Zombie_Spawn_Positions
# 脑子位置。用数组只为表达"该地图未配置"的空状态, 引用处只取 [0]。
globalvar Brain_Positions
globalvar Current_Wave
globalvar Total_Wave_Count
globalvar Wave_Attack_Duration
globalvar Wave_Prep_Duration
globalvar Debug_Enabled
globalvar Is_Attack_Phase
globalvar Difficulty_Level
globalvar Wave_Attack_Time_Left
globalvar Wave_Prep_Time_Left
globalvar Zombie_Alive_Limit
globalvar Zombie_Wave_Heroes
globalvar Zombie_Hero_Pool
globalvar Tank_Hero_Pool
globalvar Damage_Hero_Pool
globalvar Support_Hero_Pool
globalvar Hero_Pool_Size_By_Role
globalvar Finished_Wave_Count
globalvar Upgrade_Catalog
globalvar Tech_Catalog_Indexes
globalvar Stat_Catalog_Indexes
# 子程序当前操作的玩家与循环下标。OverPy 子程序不支持参数, 用同步临时变量传递。
globalvar Target_Player
globalvar Loop_Index
# 池表子程序专用的循环下标。池表会被"正在遍历玩家"的调用方间接调用,
# 共用 Loop_Index 会把外层计数改掉, 所以另开一个。
globalvar Pool_Index
# OverPy 只允许单字母的隐式临时变量。需要具名的临时工作值只能显式声明。
globalvar Player_List
# 获得科技的统一入口(progression.opy 的 feskaAcquireTech): 本次发放的科技 id 与是否来自质变/潘多拉。
# 潘多拉重掷用的新列表与目录行缓存, 以及逐项发牌用的独立循环下标。
globalvar Granted_Tech_Id
globalvar Granted_Tech_Is_Transmuted
globalvar Rolled_Tech_Ids
globalvar Roll_Index
globalvar Tech_Row_Cache
# 潘多拉的魔盒的持有者: 清全队护盾池会改写 Target_Player, 需要留存一份。
globalvar Pandora_Owner
globalvar Ready_Ability_Buttons
globalvar Blocked_Player_Names
# 动态难度: 上次生效的玩家数与波次(变化时重算僵尸伤害修正), 以及两个伤害修正句柄。
globalvar Difficulty_Applied_Player_Count
globalvar Difficulty_Applied_For_Wave
globalvar Zombie_Received_Modification_Id
globalvar Zombie_Damage_Modification_Id
# 佛法自然: 光环修改器句柄与中心; 特效扫描节流时间。
globalvar Dharma_Mod_Id
globalvar Dharma_Mod_Owner
globalvar Dharma_Holder
globalvar Dharma_Orb_Next_At
globalvar Effect_Targets
# 死亡之舞: 本次结算转出的流血总量。
globalvar Bleed_Amount
# 共用临时生命池表: 子程序入参与重组数组时的工作变量。
# 这里没有 Temp_Pool_Type —— Add Health Pool 的 Health Type 是枚举常量槽, 不能经变量中转,
# 类型一律由 feskaAddTempPool 按标签分派后写内联字面量。
globalvar Temp_Pool_Tag
globalvar Temp_Pool_Amount
globalvar Temp_Pool_Expire
globalvar Temp_Pool_Keep_Ids
globalvar Temp_Pool_Keep_Handles
globalvar Temp_Pool_Keep_Expire
# 循环往复: 冷却压缩子程序的入参(按键、状态表下标、是否正在使用)。
globalvar Cooldown_Button
globalvar Cooldown_Slot
globalvar Cooldown_In_Use

globalvar Player_Respawn_Wave_Interval 48
# 僵尸生命缩放: 本波算出的生命百分比与已计算的波次。初始值在 "[Mode]: Initialize" 里写,
# 这里不能写数字: globalvar 名字后的数字是变量下标, 不是初始值。
globalvar Zombie_Health_Percent
globalvar Zombie_Health_Wave
globalvar Endless_Enabled

# 目录每行的列下标。3 为唯一性标志(仅光子护盾为 1, 判定仍按 Tech_Id)。
#!define UPGRADE_COLUMN_NAME 0
#!define UPGRADE_COLUMN_DESCRIPTION 1
#!define UPGRADE_COLUMN_KIND 2
#!define UPGRADE_COLUMN_ENABLED 4
#!define UPGRADE_COLUMN_DAMAGE 5
#!define UPGRADE_COLUMN_HEALTH 6
#!define UPGRADE_COLUMN_HEALING 7
# 技能强化的适配英雄池, 只有 UPGRADE_KIND_SKILL 行有内容, 其他行填空数组。
#!define UPGRADE_COLUMN_HERO_POOL 8

#!define UPGRADE_KIND_TECH 1
#!define UPGRADE_KIND_STAT 2
# 技能强化占用科技槽位与选择节奏, 但只对第 9 列英雄池里的英雄入池。
#!define UPGRADE_KIND_SKILL 3
#!define MAX_TECH_COUNT 4
# 浴血奋战只对近战/贴身英雄发牌: 远程英雄不进候选池。
#!define FESKA_BLOODBATH_HERO_POOL [Hero.REINHARDT, Hero.BRIGITTE, Hero.WINSTON, Hero.GENJI, Hero.REAPER, Hero.VENTURE, Hero.DOOMFIST, Hero.JUNKER_QUEEN, Hero.HAZARD, Hero.MAUGA, Hero.DMON, Hero.VENDETTA, Hero.TORBJORN, Hero.ANRAN]
# 一拳超人兼容: 这些英雄的近身攻击在伤害事件里分别报为主武器/副武器, 禁用对应按钮会连近身一起禁掉。
# 斩仇按用户口径列入主武器名单: 保留主武器并触发近身附加伤害。
#!define FESKA_ONE_PUNCH_PRIMARY_MELEE_HEROES [Hero.BRIGITTE, Hero.REINHARDT, Hero.TORBJORN, Hero.VENDETTA]
#!define FESKA_ONE_PUNCH_SECONDARY_MELEE_HEROES [Hero.JUNKER_QUEEN]
#!define feskaOnePunchIsMelee(hero, ability) (ability == Button.MELEE or (ability == Button.PRIMARY_FIRE and hero in FESKA_ONE_PUNCH_PRIMARY_MELEE_HEROES) or (ability == Button.SECONDARY_FIRE and hero in FESKA_ONE_PUNCH_SECONDARY_MELEE_HEROES))

# 属性强化的累加槽位, 下标即 Bonus_By_Stat[Stat_Bonus.*]。
# 5 与 7 的强化已移除, 槽位保留以免数组布局变动。
enum Stat_Bonus:
    DAMAGE = 0
    HEALTH
    HEALING
    ARMOR
    DAMAGE_REDUCTION
    HEALING_RECEIVED = 6

# 选牌界面当前展示哪一类候选。
enum Choice_Kind:
    NONE = 0
    TECH
    STAT_UPGRADE

# 科技在 Upgrade_Catalog 中的行号, 与目录行序逐行对齐, 无空位; 新条目只追加到末尾。
enum Tech_Id:
    BRUTAL = 0
    GIANT = 1
    SELF_REPAIR = 2
    LIFESTEAL = 3
    THORNS = 4
    PRESSURE_COOKER = 5
    GLASS_CANNON = 6
    SOUL_PURGE = 13
    ICE = 14
    NO_ULTIMATE = 15
    DRAW_SWORD = 16
    SNIPER = 17
    FREEZE_ALL = 18
    ABILITY_REFRESH = 19
    HEARTSTEEL = 20
    SHIELD = 21
    FLESH_REGENERATION = 22
    HEALING_TOWER = 23
    VICTORY_WILL = 24
    ULTIMATE_CHARGE = 25
    LONE_WOLF = 26
    FIRST_AID_KIT = 29
    RADIANT = 30
    CRUSADER = 31
    REACTIVE = 32
    BERSERK = 33
    IGNITE = 34
    CRIT = 35
    ULTIMATE_LOOP = 36
    EXECUTE = 37
    # 近战与前排批: 38..47 与目录追加顺序一致。
    STEADFAST = 38
    PAINFUL_HEALING = 39
    INDOMITABLE = 40
    RESOLUTE = 41
    KNOCKDOWN = 42
    SILVER_BULLET = 43
    DHARMA = 44
    DEATH_RATTLE = 45
    UNYIELDING = 46
    DEATH_DANCE = 47
    METHODICAL = 48
    ULTIMATE_BOT = 49
    JUDGMENT = 50
    BLOODBATH = 51
    COOLDOWN_LOOP = 52
    COOLDOWN_LOOP_GROWTH = 53
    REVENGE = 54
    ONE_PUNCH = 55
    CHAOS = 56
    PANDORA_BOX = 57
    ARMOR_IMPACT = 58

# 共用临时生命池的来源标签: 一条记录 = 一个池, 同标签可有多条(痛苦疗愈的每次受击)。
# 整池重建型来源(光子护盾/血肉再生/反应装甲/坚定)每次重建前按标签清掉旧记录。
# 新增标签必须在 feskaAddTempPool 里补一条对应 Health 类型的 addHealthPool 分支, 否则池不会被创建。
enum Temp_Pool_Id:
    SHIELD = 0
    FLESH_REGENERATION
    REACTIVE
    STEADFAST
    PAINFUL_HEALING

# 属性强化在 Upgrade_Catalog 中的行号, 与目录行序逐行对齐, 无空位。
enum Stat_Upgrade_Id:
    DAMAGE = 7
    HEALTH = 8
    HEALING = 9
    BALANCED = 10
    RESONANCE = 11
    NOURISHMENT = 12
    ARMOR = 27
    DAMAGE_REDUCTION = 28

#!define feskaGrowthAt(progress, base, span) round(base + span * progress)
# 全部成长型科技的成长进度只覆盖总波次的一半: 后半程维持满值, 不在最终波才到顶。改分母即改压缩程度。
#!define feskaGrowthProgressRatio() min(max((Current_Wave - 1) / max((Total_Wave_Count - 1) / 2, 1), 0), 1)
#!define feskaGrowthHeartsteel() feskaGrowthAt(feskaGrowthProgressRatio(), 10, 15)
# 歌利亚体型倍率与心之钢每层体型增量。Start Scaling Player 的 Scale 无 2.0 上限(设 8 即 8 倍),
# 但玩家越大服务器负载越高, 极端值需配合 Disable Movement Collision With Environment。
#!define feskaGiantScale() 2
#!define feskaHeartsteelScaleStep() 0.06
#!define feskaPoolGrowthValue() feskaGrowthAt(feskaGrowthProgressRatio(), 50, 200)
# 可持有的科技数上限: 开局第 0 波(首轮准备阶段)即可选第 1 项, 之后每完成 2 波进攻再开一项。
#!define feskaTechAllowance() (floor(Finished_Wave_Count / 2) + 1)

# 潘多拉的魔盒只在这份固定预置池里重掷, 并且排除当前持有的科技("变为"即换掉)。
# 排除在池外: 唯一/限量(光盾/佛法自然/大招工具人)、英雄限定(灼蚀/浴血奋战)、
# 弹药依赖(银质子弹/一板一眼)、互相冲突(回归基本功/我按Q辣/绝对零度、循环往复/无限循环往复)、
# 极端禁用(一拳超人)与这两张自身。加条目要先确认该项的持久状态能在 pandora.opy 里撤销。
#!define FESKA_PANDORA_TECH_POOL [Tech_Id.BRUTAL, Tech_Id.GIANT, Tech_Id.LIFESTEAL, Tech_Id.THORNS, Tech_Id.PRESSURE_COOKER, Tech_Id.GLASS_CANNON, Tech_Id.SOUL_PURGE, Tech_Id.DRAW_SWORD, Tech_Id.SNIPER, Tech_Id.ABILITY_REFRESH, Tech_Id.HEARTSTEEL, Tech_Id.FLESH_REGENERATION, Tech_Id.HEALING_TOWER, Tech_Id.VICTORY_WILL, Tech_Id.FIRST_AID_KIT, Tech_Id.CRUSADER, Tech_Id.REACTIVE, Tech_Id.BERSERK, Tech_Id.CRIT, Tech_Id.ULTIMATE_LOOP, Tech_Id.EXECUTE, Tech_Id.INDOMITABLE, Tech_Id.KNOCKDOWN, Tech_Id.UNYIELDING, Tech_Id.DEATH_DANCE, Tech_Id.JUDGMENT, Tech_Id.REVENGE]

# setMaxHealth 只接受百分比(相对英雄原始最大生命)。可计入最大生命值是绝对点数:
# 英雄原始最大生命×(100+生命加成)% + 心之钢永久增量 + 护甲强化。
# 光子护盾/血肉/反应装甲等本来源生命池不计入, 防止百分比效果把自己新增的生命值再次计入。
# Base_Max_Health 是 Base_Health_Parts 的合计槽, 在初始化与换英雄时读取工坊实际属性, 不维护英雄基础属性表。
#!define feskaHealthPercent(p) (100 + p.Bonus_By_Stat[Stat_Bonus.HEALTH])
#!define feskaMaxHealth(p) (p.Base_Max_Health * (100 + p.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100 + p.Heartsteel_Flat_Health + 25 * p.Bonus_By_Stat[Stat_Bonus.ARMOR])
#!define feskaReactiveArmor(p) ceil(100 + feskaMaxHealth(p) * 0.1)
# 狂战士之魂: 总生命上限变为可计入最大生命值的 21 倍(2000% 额外 + 100% 基础)。
# setMaxHealth 按英雄原始最大生命的百分比设置且生命池另行叠加, 因此百分比里含生命池的 20 倍补偿。
#!define feskaBerserkPercent(p) (2100 + 21 * p.Bonus_By_Stat[Stat_Bonus.HEALTH] + 2000 * (p.Heartsteel_Flat_Health + 25 * p.Bonus_By_Stat[Stat_Bonus.ARMOR]) / p.Base_Max_Health)
#!define feskaBerserkMaxHealth(p) (21 * feskaMaxHealth(p))
# 复仇: 阵亡队友数 = 队伍人数 - 存活人数, 现算不存状态。
#!define feskaDamagePercent(p) (100 + p.Bonus_By_Stat[Stat_Bonus.DAMAGE] + (20 if p.Is_Alone else 0) + (25 * (getNumberOfPlayers(Team.2) - getNumberOfLivingPlayers(Team.2)) if Tech_Id.REVENGE in p.Owned_Tech_Ids else 0) + p.Missing_Health_Percent)
# 减伤按加算: 属性强化、一夫当关、坚韧、不屈意志相加后统一封顶 90%, 最低仍受 10% 伤害。
#!define feskaReceivedPercent(p) (100 - min(p.Bonus_By_Stat[Stat_Bonus.DAMAGE_REDUCTION] + (15 if p.Is_Alone else 0) + (40 if p.Is_Resolute else 0) + p.Missing_Health_Percent, 90))
# 缺失生命百分比: 分母用可计入最大生命值, 生命池吸收掉的部分不算失血(护盾挡下的伤害不该给增伤)。
#!define feskaMissingHealthPercent(p) min(max(100 - 100 * p.getHealth() / max(feskaMaxHealth(p), 1), 0), 100)

# 非无尽模式打完设置的最大攻击波次即结束; 无尽模式打完最大攻击波次后继续, 最多到 45 波。
# 45 波 × (20 秒准备 + 60 秒进攻) = 1 小时, 避免单局太长导致房间被关掉。
# 所有波次规则统一比较 waveProgressionLimit()。
#!define ENDLESS_WAVE_LIMIT 45
#!define waveProgressionLimit() (ENDLESS_WAVE_LIMIT if Endless_Enabled else Total_Wave_Count)
# 无尽模式已打完设置的最大波次即达成胜利目标: 之后的任意终局都判玩家胜利。
#!define endlessGoalReached() (Endless_Enabled and Finished_Wave_Count >= Total_Wave_Count)

# 动态难度: 难度预设给出两项基准百分比, 玩家数每多 1 人在基准上叠加。下标为 Difficulty_Level(简单/困难/专家/地狱)。
# 两项依次是僵尸承受伤害(越低越减伤)、僵尸造成伤害。僵尸生命值不随难度和人数量调整。
#!define DIFFICULTY_MITIGATION_PERCENT [0, 5, 10, 15]
#!define DIFFICULTY_DAMAGE_PERCENT [100, 115, 130, 150]
# AI 数量上限按难度: 地狱(下标 3)提高到 18, 其余保持 13。
#!define DIFFICULTY_AI_LIMIT [13, 13, 13, 18]
# 僵尸复活请求值(实测实际等待约比请求少 2 秒): 最后一波 2, 地狱其余波 1, 其余 4。
#!define zombieRespawnTime() (2 if Current_Wave == waveProgressionLimit() else (1 if Difficulty_Level == 3 else 4))
#!define DIFFICULTY_PLAYER_COUNT() max(getNumberOfPlayers(Team.2), 1)
#!define zombieDamageReceivedPercent() (100 - DIFFICULTY_MITIGATION_PERCENT[Difficulty_Level] - 3 * (DIFFICULTY_PLAYER_COUNT() - 1))
#!define zombieDamagePercent() (DIFFICULTY_DAMAGE_PERCENT[Difficulty_Level] + 10 * (DIFFICULTY_PLAYER_COUNT() - 1))
# AI 数量按难度爬到「AI 上限」: 简单整局线性, 困难第 6 波, 专家第 4 波, 地狱第 1 波。
#!define DIFFICULTY_RAMP_WAVE() [Total_Wave_Count, 6, 4, 1][Difficulty_Level]
# 单波配额, 按「进攻中的波次」或「即将进攻的波次」现算。
# 用宏而不是准备阶段写入的全局变量: 那需要依赖波次规则的执行时机,
# 一旦准备阶段规则还没跑到赋值那行, 生成规则会读到初始值并把整局僵尸数卡死。
# 数量上限由工坊扩展「生成更多机器人」抬高(基础每队 6 只, 扩展 +12), 所以配额直接按设置发满。
#!define zombieWaveQuota(wave) min(Zombie_Alive_Limit, max(1, ceil(Zombie_Alive_Limit * min(wave, DIFFICULTY_RAMP_WAVE()) / DIFFICULTY_RAMP_WAVE())))
#!define zombieCurrentWave() (Current_Wave if Is_Attack_Phase else Current_Wave + 1)
#!define zombieWaveQuotaNow() zombieWaveQuota(zombieCurrentWave())

# 波次成长曲线: 从第 1 波起按已进行波数成长(第 n 波取 n-1), 非无尽与无尽通用; 无尽超过最大攻击波次后沿同一条曲线继续。
# 用二次曲线(线性项 + 平方项): 前几波增量温和, 越往后每波增量越大, 抵消满科技后每波一次属性强化的持续成长。
# 生命加成直接加到 Zombie_Health_Percent(与总血池换算结果相加); 伤害加成加到 zombieDamagePercent();
# 减伤是僵尸受到伤害的百分点减免(Linear 且封顶, 从 zombieDamageReceivedPercent() 里扣除)。
#!define waveGrowthIndex() (zombieCurrentWave() - 1)
#!define zombieWaveHealthBonusPercent() (8 * waveGrowthIndex() + 0.7 * waveGrowthIndex() * waveGrowthIndex())
#!define zombieWaveDamageBonusPercent() (3.5 * waveGrowthIndex() + 0.35 * waveGrowthIndex() * waveGrowthIndex())
#!define ZOMBIE_WAVE_MITIGATION_CAP 25
#!define zombieWaveMitigationPercent() min(waveGrowthIndex(), ZOMBIE_WAVE_MITIGATION_CAP)

#!define feskaCardPosition(x, y) (localPlayer.getEyePosition() + 30 * (x * worldVector(Vector.LEFT, localPlayer, Transform.ROTATION) + y * directionFromAngles(localPlayer.getHorizontalFacingAngle(), localPlayer.getVerticalFacingAngle() - 90) + 3 * localPlayer.getFacingDirection()))

# 僵尸 AI 与英雄机制状态。布尔量统一 Is_ 前缀。
playervar Chase_Target_Player
playervar Last_Teleported_Hero
playervar Spawn_Time
playervar Target_Refresh_Time
playervar Allowed_Hero_Pool
playervar Visible_Target_Candidates
playervar Last_Progress_Position
playervar No_Progress_Count

# 成长状态属于玩家, 跨波次/死亡/换英雄保留, 离场清理伤害调整句柄与生命池。
playervar Is_Initialized
playervar Owned_Tech_Ids
# 与 Owned_Tech_Ids 下标一一对应: 该槽科技是否由质变/潘多拉重掷得到, HUD 据此加"已质变："前缀。
playervar Transmuted_Tech_Flags
# 英雄基础生命值组成: 一个玩家变量数组, 通过成员别名访问。
# 下标 0 普通生命, 1 护甲, 2 护盾, 3 合计。初始化与换英雄时读取工坊实际属性。
# 坚定的 75% 加成用 Base_Armor, 不读含自身池的总护甲。
playervar Base_Health_Parts
#!defineMember Base_Health Base_Health_Parts[0]
#!defineMember Base_Armor Base_Health_Parts[1]
#!defineMember Base_Shields Base_Health_Parts[2]
#!defineMember Base_Max_Health Base_Health_Parts[3]
playervar Pending_Stat_Upgrade_Count
playervar Taken_Stat_Upgrade_Count
playervar Bonus_By_Stat
playervar Damage_Modification_Id
playervar Damage_Modification_Percent
playervar Received_Modification_Id
playervar Received_Modification_Percent
playervar Sword_Range_Modification_Id
playervar Card_Upgrade_Ids
# 本轮候选: 发牌时先写入过滤后的抽池, 抽完即裁剪成本轮刷新预留(未上屏的 3 张)。
playervar Candidate_Upgrade_Ids
playervar Selected_Card_Index
playervar Card_Rerolled_Flags
playervar Is_Card_Panel_Visible
playervar Current_Choice_Kind
playervar Chosen_Upgrade_Id
playervar Is_Choice_Locked
playervar Restored_For_Hero
# 死亡后需要重放一次属性恢复(重生路径), 与真正换英雄区分: 换英雄才重捕英雄原始最大生命
playervar Needs_Stat_Restore
playervar Armor_Health_Pool
playervar Elimination_Baseline
playervar Heartsteel_Flat_Health
playervar Heartsteel_Health_Pool
playervar Victory_Will_Used_This_Wave
playervar Is_Alone
playervar Is_Spawning_Derived_Damage
playervar Is_Berserk
# 狂战士之魂: 未激活期间的不死守卫已武装(持有者只有一条等待规则在跑)
playervar Is_Berserk_Guard_Armed
playervar Heartsteel_Stacks
playervar Tech_Effect_Ids
playervar Victory_Will_Effect_End
# 神圣光辉: 罩子与音效在选牌时一次创建, 这个时间戳只负责开关可见性。
playervar Radiant_Aura_Until
# 生命池分两类。护甲强化与心之钢各自持一个句柄(来源唯一、整池重建, 句柄就在各自字段里);
# 光子护盾/血肉再生/反应装甲/坚定/痛苦疗愈走下面的共用临时池表, 因为痛苦疗愈
# 需要"一次受击一条记录、各自到期", 单句柄表达不了。
# 共用临时池表: 三张平行数组, 下标一一对应。到期时间是绝对时间, 0 表示不按时间到期。
playervar Temp_Pool_Ids
playervar Temp_Pool_Handles
playervar Temp_Pool_Expire_At
# 不屈意志: 按缺失生命换算的增伤与减伤百分点, 由低频规则维护。
playervar Missing_Health_Percent
# 坚韧: 受击后的 4 秒减伤窗口。
playervar Is_Resolute
playervar Resolute_Until
# 已移除的近战连击/近身格挡占用槽位, 保留声明以免后续玩家变量顺移。
playervar Melee_Combo_Stacks
playervar Melee_Combo_Expires_At
playervar Is_Close_Guard
# 浴血奋战: 下次可回复的绝对时间。
playervar Bloodbath_Next_At
# 银质子弹: 弹夹有子弹时记录的弹量; 最后一发结算后置 0, 防止重复触发。
playervar Ammo_Before_Hit
# 一板一眼: 上一发命中时的弹量(同发多目标去重)。
playervar Methodical_Ammo_Before_Hit
# 佛法自然: 僵尸身上的"乱"特效实体(0 表示没有)。
playervar Dharma_Orb_Id
# 已出现过的科技: 亮出过的科技(含被刷新掉的)永久退出抽池, 不论是否选中。
playervar Seen_Tech_Ids
# 僵尸生命缩放: 已应用的英雄、百分比与波次。
playervar Zombie_Health_Applied_Hero
playervar Zombie_Health_Applied_Percent
playervar Zombie_Health_Applied_Wave
# 科技抽池: 只随英雄变化的子集, 与生成它的英雄一起缓存; Base_Hero 为空表示尚未生成。
playervar Tech_Pool_Base
playervar Tech_Pool_Base_Hero
# 循环往复: 技能 1/技能 2/副武器/换弹/跳跃上次扫描到的剩余冷却, 下标见 FESKA_SLOT_*。
# 冷却只会随时间下降, 读数变大即判定为新一次施放, 归零即本次冷却结束。
playervar Cooldown_Last_Seen
# 本次冷却是否已经压过, 防止同一次冷却被反复压缩。
playervar Cooldown_Applied
# 同一次扫描的读数工作值, 避免同一条表达式重复读取冷却。
playervar Cooldown_Probe
# 选牌音效: 卡面上屏时创建的纳米激素强化音效实体与到期绝对时间, 到期由清理规则销毁。
playervar Choice_Sound_Effect_Id
playervar Choice_Sound_Until
# 裁决使: 对生命值低于 30% 的敌人增伤的伤害调整句柄。
playervar Judgment_Modification_Id
# 装甲冲击: 已使用技能、下一次主武器/近战命中附带护甲加伤。
playervar Is_Armor_Impact_Armed
