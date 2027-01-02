#!mainFile "../main.opy"

globalvar Zombie_Spawn_Positions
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
globalvar Pool_Index
# OverPy 只允许单字母的隐式临时变量。需要具名的临时工作值只能显式声明。
globalvar Player_List
globalvar Granted_Tech_Id
globalvar Granted_Tech_Is_Transmuted
globalvar Rolled_Tech_Ids
globalvar Roll_Index
globalvar Tech_Row_Cache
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
globalvar Bleed_Amount
# 共用临时生命池表: 子程序入参与重组数组时的工作变量。
# 这里没有 Temp_Pool_Type —— Add Health Pool 的 Health Type 是枚举常量槽, 不能经变量中转,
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
# 这里不能写数字: globalvar 名字后的数字是变量下标, 不是初始值。
globalvar Zombie_Health_Percent
globalvar Zombie_Health_Wave
globalvar Endless_Enabled
# 单卡替换: 刷新玩家手牌里不再合法的牌时的工作变量, 用独立下标避免覆盖调用方的 Loop_Index。
globalvar Refresh_Index
globalvar Reserve_Cards_Cache
globalvar New_Reserve_Cards
globalvar Refill_Tech_Id
# 小 BOSS: 本波英雄、当前 BOSS 玩家句柄、已生成波次(防重复生成)、角色光环修改器与下次大招充能时间。
globalvar Boss_Hero
globalvar Boss_Player
globalvar Boss_Spawned_Wave
globalvar Boss_Damage_Modification_Id
globalvar Boss_Ult_Ready_At
globalvar Boss_Support_Regen_At
globalvar Boss_Lucio_Crossfade_At
# 普通僵尸下次允许放大招的时间点(按 getTotalTimeElapsed 计时, 跨波无需重置); 追加在全局变量末尾以免改变已有变量槽位。
globalvar Zombie_Ult_Next_At
# 修改版基础血量检测的合法上限临时值; 追加在末尾以免改变已有变量槽位。
globalvar Legal_Max_Health
# 限量科技名额过滤循环的当前科技; 追加在末尾以免改变已有变量槽位。
globalvar Limited_Tech
# 共享冷却扣减子程序的入参: 要处理的按键表、每个按键减少的秒数、当前读到的冷却值; 追加在末尾以免改变已有变量槽位。
globalvar Cooldown_Reduce_Buttons
globalvar Cooldown_Reduce_Amount
globalvar Cooldown_Current
# 伤害修正刷新子程序缓存一次百分比宏求值, 避免同一轮里反复扫描人数; 追加在末尾以免改变已有变量槽位。
globalvar Feska_Percent_Cache
# 炼狱熔流灼烧表单趟重建时的暂存列; 追加在末尾以免改变已有变量槽位。
globalvar Conduit_Keep_Targets
globalvar Conduit_Keep_Stacks
globalvar Conduit_Keep_Expires
globalvar Conduit_Keep_Next
globalvar Conduit_Tick_Expires
# 单卡替换/刷新时当前处理的科技 id, 避免把候选数组下标表达式重复展开进英雄资格宏; 追加在末尾以免改变已有变量槽位。
globalvar Refresh_Tech_Id
# 僵尸预生成循环的下标; 不能复用共享的 Loop_Index: 循环中的 wait 会让其他规则的 for 覆盖它。追加在末尾以免改变已有变量槽位。
globalvar Zombie_Preload_Index

#!define STR_LICENSE_PERMIT "在原作者许可的前提下，可基于本模式及其代码进行非商用二次创作与发布"

#!define UPGRADE_COLUMN_NAME 0
#!define UPGRADE_COLUMN_DESCRIPTION 1
#!define UPGRADE_COLUMN_KIND 2
#!define UPGRADE_COLUMN_ENABLED 4
#!define UPGRADE_COLUMN_DAMAGE 5
#!define UPGRADE_COLUMN_HEALTH 6
#!define UPGRADE_COLUMN_HEALING 7
#!define UPGRADE_COLUMN_HERO_POOL 8

#!define UPGRADE_KIND_TECH 1
#!define UPGRADE_KIND_STAT 2
#!define UPGRADE_KIND_SKILL 3
#!define MAX_TECH_COUNT 4
#!define FESKA_BLOODBATH_HERO_POOL [Hero.REINHARDT, Hero.BRIGITTE, Hero.WINSTON, Hero.GENJI, Hero.REAPER, Hero.VENTURE, Hero.DOOMFIST, Hero.JUNKER_QUEEN, Hero.HAZARD, Hero.MAUGA, Hero.DMON, Hero.VENDETTA, Hero.TORBJORN, Hero.ANRAN]
#!define FESKA_MERCY_STRIKE_HERO_POOL [Hero.ANA, Hero.BAPTISTE, Hero.BRIGITTE, Hero.ILLARI, Hero.JETPACK_CAT, Hero.JUNO, Hero.KIRIKO, Hero.LIFEWEAVER, Hero.LUCIO, Hero.MERCY, Hero.MIZUKI, Hero.MOIRA, Hero.WUYANG, Hero.ZENYATTA]
#!define FESKA_HEALTH_TECH_HERO_POOL [Hero.DVA, Hero.DOOMFIST, Hero.HAZARD, Hero.JUNKER_QUEEN, Hero.MAUGA, Hero.ORISA, Hero.RAMATTRA, Hero.REINHARDT, Hero.ROADHOG, Hero.SIGMA, Hero.WINSTON, Hero.ZARYA, Hero.BRIGITTE, Hero.TORBJORN, Hero.REAPER, Hero.VENTURE, Hero.MEI, Hero.BASTION, Hero.DMON, Hero.VENDETTA, Hero.ANRAN, Hero.MERCY, Hero.JETPACK_CAT]
#!define FESKA_CONDUIT_HERO_POOL [Hero.ORISA, Hero.REINHARDT, Hero.ROADHOG, Hero.SIGMA, Hero.WRECKING_BALL, Hero.WINSTON, Hero.DOOMFIST, Hero.JUNKER_QUEEN, Hero.RAMATTRA, Hero.MAUGA, Hero.HAZARD, Hero.DMON, Hero.ASHE, Hero.CASSIDY, Hero.ECHO, Hero.GENJI, Hero.HANZO, Hero.JUNKRAT, Hero.PHARAH, Hero.SOLDIER, Hero.SYMMETRA, Hero.SOMBRA, Hero.TRACER, Hero.TORBJORN, Hero.WIDOWMAKER, Hero.SOJOURN, Hero.VENTURE, Hero.VENDETTA, Hero.EMRE, Hero.ANRAN, Hero.SIERRA, Hero.SHION, Hero.HUDSON, Hero.ANA, Hero.BRIGITTE, Hero.MOIRA, Hero.ILLARI, Hero.JUNO, Hero.WUYANG, Hero.MIZUKI]
# 主副武器各有独立弹药池的英雄; 一板一眼只读写 getAmmo(0)/getMaxAmmo(0), 对这些英雄会漏算另一把武器。
#!define FESKA_MULTI_AMMO_HERO_POOL [Hero.ANRAN, Hero.BAPTISTE, Hero.FREJA, Hero.KIRIKO, Hero.LIFEWEAVER]
# 无法触发暴击类科技(依赖 eventWasCriticalHit, 仅常规暴击可触发, 技能暴击不触发)的英雄。
#!define FESKA_NO_CRIT_HERO_POOL [Hero.ANA, Hero.BRIGITTE, Hero.JUNKRAT, Hero.MOIRA, Hero.PHARAH, Hero.REINHARDT, Hero.SIGMA, Hero.SYMMETRA, Hero.VENDETTA, Hero.VENTURE, Hero.WINSTON, Hero.WUYANG, Hero.ZARYA]
#!define FESKA_ONE_PUNCH_PRIMARY_MELEE_HEROES [Hero.BRIGITTE, Hero.REINHARDT, Hero.TORBJORN, Hero.VENDETTA]
#!define FESKA_ONE_PUNCH_SECONDARY_MELEE_HEROES [Hero.JUNKER_QUEEN]
#!define feskaOnePunchIsMelee(hero, ability) (ability == Button.MELEE or (ability == Button.PRIMARY_FIRE and hero in FESKA_ONE_PUNCH_PRIMARY_MELEE_HEROES) or (ability == Button.SECONDARY_FIRE and hero in FESKA_ONE_PUNCH_SECONDARY_MELEE_HEROES))
# 技能冷却按键表: 顺序与 cooldown_loop.opy 的 FESKA_SLOT_* 一致(技能1、技能2、副武器、换弹、跳跃), 顺序变动时两处一起改。
#!define FESKA_ABILITY_COOLDOWN_BUTTONS [Button.ABILITY_1, Button.ABILITY_2, Button.SECONDARY_FIRE]
#!define FESKA_ALL_COOLDOWN_BUTTONS [Button.ABILITY_1, Button.ABILITY_2, Button.SECONDARY_FIRE, Button.RELOAD, Button.JUMP]

enum Stat_Bonus:
    DAMAGE = 0
    HEALTH
    HEALING
    ARMOR
    DAMAGE_REDUCTION
    LIFESTEAL = 5
    HEALING_RECEIVED = 6
    OMNIVAMP = 7

enum Choice_Kind:
    NONE = 0
    TECH
    STAT_UPGRADE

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
    MERCY_STRIKE = 59
    GIANT_SLAYER = 60
    UPPERCUT = 61
    NIMBLE_STRIKE = 62
    # 63、64 为属性强化（生命汲取、全能吸血）的目录槽位。
    INFERNAL_CONDUIT = 65

# 新增标签必须在 feskaAddTempPool 里归入对应 Health 类型与是否可恢复的分支, 否则池不会被创建成预期类型。
enum Temp_Pool_Id:
    SHIELD = 0
    FLESH_REGENERATION
    REACTIVE
    STEADFAST
    PAINFUL_HEALING
    BERSERK

enum Stat_Upgrade_Id:
    DAMAGE = 7
    HEALTH = 8
    HEALING = 9
    BALANCED = 10
    RESONANCE = 11
    NOURISHMENT = 12
    ARMOR = 27
    DAMAGE_REDUCTION = 28
    LIFESTEAL = 63
    OMNIVAMP = 64

#!define FESKA_STAT_LIFESTEAL_PERCENT 10
#!define FESKA_STAT_OMNIVAMP_PERCENT 5

#!define feskaGrowthAt(progress, base, span) round(base + span * progress)
#!define feskaGrowthProgressRatio() min(max((Current_Wave - 1) / max((Total_Wave_Count - 1) / 2, 1), 0), 1)
#!define feskaGrowthHeartsteel() feskaGrowthAt(feskaGrowthProgressRatio(), 10, 15)
# 歌利亚体型倍率与心之钢每层体型增量。Start Scaling Player 的 Scale 无 2.0 上限(设 8 即 8 倍),
# 但玩家越大服务器负载越高, 极端值需配合 Disable Movement Collision With Environment。
#!define feskaGiantScale() 2
#!define feskaHeartsteelScaleStep() 0.06
# 当前体型倍率: 相机与 startScalingSize 共用同一口径。
#!define feskaPlayerScale(p) ((feskaGiantScale() if Tech_Id.GIANT in p.Owned_Tech_Ids else 1) + feskaHeartsteelScaleStep() * p.Heartsteel_Stacks)
#!define feskaPoolGrowthValue() feskaGrowthAt(feskaGrowthProgressRatio(), 50, 200)
#!define feskaTechAllowance() (floor(Finished_Wave_Count / 2) + 1)

#!define FESKA_HEALTH_TECH_IDS [Tech_Id.GIANT, Tech_Id.HEARTSTEEL, Tech_Id.DEATH_RATTLE, Tech_Id.ONE_PUNCH, Tech_Id.BERSERK, Tech_Id.PRESSURE_COOKER, Tech_Id.THORNS, Tech_Id.FLESH_REGENERATION, Tech_Id.REACTIVE, Tech_Id.DEATH_DANCE, Tech_Id.SELF_REPAIR]
#!define FESKA_PANDORA_TECH_POOL [Tech_Id.BRUTAL, Tech_Id.GIANT, Tech_Id.LIFESTEAL, Tech_Id.THORNS, Tech_Id.PRESSURE_COOKER, Tech_Id.GLASS_CANNON, Tech_Id.SOUL_PURGE, Tech_Id.DRAW_SWORD, Tech_Id.SNIPER, Tech_Id.ABILITY_REFRESH, Tech_Id.HEARTSTEEL, Tech_Id.FLESH_REGENERATION, Tech_Id.HEALING_TOWER, Tech_Id.VICTORY_WILL, Tech_Id.FIRST_AID_KIT, Tech_Id.CRUSADER, Tech_Id.REACTIVE, Tech_Id.BERSERK, Tech_Id.CRIT, Tech_Id.ULTIMATE_LOOP, Tech_Id.EXECUTE, Tech_Id.INDOMITABLE, Tech_Id.KNOCKDOWN, Tech_Id.UNYIELDING, Tech_Id.DEATH_DANCE, Tech_Id.JUDGMENT, Tech_Id.REVENGE]

# setMaxHealth 只接受百分比(相对英雄原始最大生命)。可计入最大生命值是绝对点数:
# Base_Max_Health 是 Base_Health_Parts 的合计槽, 在初始化与换英雄时读取工坊实际属性, 不维护英雄基础属性表。
# 当前开放队列最高基础血量 575(毛加), 留 50 余量覆盖威能/被动误差。
#!define MAX_HERO_BASE_HEALTH 625
#!define feskaHealthPercent(p) (100 + p.Bonus_By_Stat[Stat_Bonus.HEALTH])
#!define feskaMaxHealth(p) (p.Base_Max_Health * (100 + p.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100 + p.Heartsteel_Flat_Health + 25 * p.Bonus_By_Stat[Stat_Bonus.ARMOR])
#!define feskaReactiveArmor(p) ceil(100 + feskaMaxHealth(p) * 0.1)
# 狂战士之魂: 1000% 额外不可恢复生命池; 自损按 11 倍最大生命值(基础 + 额外池)的 10% 计。
#!define feskaBerserkPool(p) (10 * feskaMaxHealth(p))
#!define feskaBerserkMaxHealth(p) (11 * feskaMaxHealth(p))
#!define feskaDamagePercent(p) ((100 + p.Bonus_By_Stat[Stat_Bonus.DAMAGE] + (20 if p.Is_Alone else 0) + (25 * (getNumberOfPlayers(Team.2) - getNumberOfLivingPlayers(Team.2)) if Tech_Id.REVENGE in p.Owned_Tech_Ids else 0) + p.Missing_Health_Percent) * (0.1 if p.Is_Modified_Version else 1))
#!define feskaReceivedPercent(p) (500 if p.Is_Modified_Version else 100 - min(p.Bonus_By_Stat[Stat_Bonus.DAMAGE_REDUCTION] + (15 if p.Is_Alone else 0) + (40 if p.Is_Resolute else 0) + p.Missing_Health_Percent, 90))
#!define feskaMissingHealthPercent(p) min(max(100 - 100 * p.getHealth() / max(feskaMaxHealth(p), 1), 0), 100)

#!define ENDLESS_WAVE_LIMIT 45
#!define waveProgressionLimit() (ENDLESS_WAVE_LIMIT if Endless_Enabled else Total_Wave_Count)
#!define endlessGoalReached() (Endless_Enabled and Finished_Wave_Count >= Total_Wave_Count)

#!define DIFFICULTY_MITIGATION_PERCENT [0, 5, 10, 15]
# 属性强化波次从第 8 波开始: 4 个科技位到第 7 波选满, 第 8 波备战开始出属性强化牌。
#!define BOSS_START_WAVE (MAX_TECH_COUNT * 2)
#!define DIFFICULTY_DAMAGE_PERCENT [110, 125, 140, 160]
#!define DIFFICULTY_AI_LIMIT [13, 13, 13, 18]
# 僵尸复活请求值(实测实际等待约比请求少 2 秒): 最后一波 2, 地狱其余波 1, 其余 4。
#!define zombieRespawnTime() (2 if Current_Wave == waveProgressionLimit() else (1 if Difficulty_Level == 3 else 4))
#!define DIFFICULTY_PLAYER_COUNT() max(getNumberOfPlayers(Team.2), 1)
#!define zombieDamageReceivedPercent() (100 - DIFFICULTY_MITIGATION_PERCENT[Difficulty_Level] - 3 * (DIFFICULTY_PLAYER_COUNT() - 1))
#!define zombieDamagePercent() (DIFFICULTY_DAMAGE_PERCENT[Difficulty_Level] + 10 * (DIFFICULTY_PLAYER_COUNT() - 1))
#!define DIFFICULTY_RAMP_WAVE() [Total_Wave_Count, 6, 4, 1][Difficulty_Level]
# 数量上限由工坊扩展「生成更多机器人」抬高(基础每队 6 只, 扩展 +12), 所以配额直接按设置发满。
# BOSS 在场时共用同一配额(1 只 BOSS + 配额减 1 只普通僵尸); BOSS 未生成时不扣普通配额, 避免白少一只普通僵尸。
#!define zombieBaseQuota(wave) min(Zombie_Alive_Limit, max(1, ceil(Zombie_Alive_Limit * min(wave, DIFFICULTY_RAMP_WAVE()) / DIFFICULTY_RAMP_WAVE())))
#!define zombieNormalQuota(wave) (zombieBaseQuota(wave) - (1 if Boss_Player != null else 0))
#!define zombieCurrentWave() (Current_Wave if Is_Attack_Phase else Current_Wave + 1)
#!define zombieNormalQuotaNow() zombieNormalQuota(zombieCurrentWave())
#!define isBossWave() (zombieCurrentWave() >= BOSS_START_WAVE)
# 场上有已重生(存活且在场)的 BOSS 时波次不因倒计时归零而结束; BOSS 阵亡或被卡掉未重生后恢复正常收尾。
#!define hasLivingBoss() (Boss_Player != null and Boss_Player.hasSpawned())

# 小 BOSS: 每波钦定第一只已刷出的普通僵尸为 BOSS, 按英雄职责给全队僵尸提供一种角色光环。
#!define BOSS_ROLE_TANK 0
#!define BOSS_ROLE_DAMAGE 1
#!define BOSS_ROLE_SUPPORT 2
#!define BOSS_TANK_HEROES [Hero.DVA, Hero.ORISA, Hero.RAMATTRA, Hero.DOOMFIST, Hero.ZARYA, Hero.MAUGA, Hero.JUNKER_QUEEN, Hero.WINSTON, Hero.REINHARDT, Hero.SIGMA, Hero.ROADHOG, Hero.HAZARD]
#!define BOSS_SUPPORT_HEROES [Hero.BRIGITTE, Hero.ILLARI, Hero.ANA, Hero.BAPTISTE, Hero.JUNO, Hero.ZENYATTA, Hero.MOIRA, Hero.MERCY, Hero.KIRIKO, Hero.LUCIO]
#!define BOSS_DAMAGE_HEROES [Hero.HUDSON, Hero.SYMMETRA, Hero.MEI, Hero.HANZO, Hero.CASSIDY, Hero.ECHO, Hero.BASTION, Hero.SOLDIER, Hero.FREJA, Hero.TORBJORN, Hero.VENTURE, Hero.REAPER, Hero.PHARAH, Hero.GENJI, Hero.TRACER, Hero.SOJOURN, Hero.ASHE, Hero.SOMBRA, Hero.WIDOWMAKER]
#!define bossRole(hero) (BOSS_ROLE_TANK if hero in BOSS_TANK_HEROES else BOSS_ROLE_SUPPORT if hero in BOSS_SUPPORT_HEROES else BOSS_ROLE_DAMAGE)
#!define BOSS_HEALTH_MULTIPLIER 16
# 小 BOSS 受到伤害随已损失生命变化: 满血受伤 100%, 按已损失比例线性减伤, 上限 80%。
#!define BOSS_MITIGATION_MAX_PERCENT 80
#!define BOSS_REGEN_PERCENT 4
# 小 BOSS 体型放大倍率: 用体型区分 BOSS, 不占 HUD。
#!define BOSS_SCALE 1.5
#!define BOSS_TANK_ARMOR_PERCENT 20
#!define BOSS_DAMAGE_BONUS_PERCENT 25
#!define BOSS_SUPPORT_REGEN_PERCENT 2
#!define BOSS_ULT_INITIAL_DELAY 6
#!define BOSS_ULT_INTERVAL 10
#!define BOSS_LUCIO_ANCHOR_DISTANCE 10
# BOSS 停步距离只控制走位靠近到哪停下, 按不按主辅武器由各英雄的条件规则单独控制。
#!define bossHoldDistance(hero) (0 if hero in [Hero.RAMATTRA, Hero.REINHARDT] else 2 if hero in [Hero.JUNKER_QUEEN, Hero.BRIGITTE] else 3 if hero in [Hero.DOOMFIST, Hero.GENJI] else 4 if hero in [Hero.WINSTON, Hero.VENTURE, Hero.TORBJORN] else 5 if hero in [Hero.REAPER, Hero.HAZARD, Hero.ORISA, Hero.DVA, Hero.SYMMETRA, Hero.CASSIDY] else 6 if hero in [Hero.ZARYA, Hero.HUDSON] else 7 if hero == Hero.MEI else 8 if hero in [Hero.MAUGA, Hero.ROADHOG, Hero.MOIRA] else 13 if hero == Hero.KIRIKO else 12 if hero == Hero.ANA else 11 if hero in [Hero.BAPTISTE, Hero.ECHO, Hero.HANZO, Hero.PHARAH] else 10)
# 不自动按大招的 BOSS: 回声人格复制不开放; 堡垒/76/索杰恩/路霸大招依赖主辅射击或等于远程扫射, 与禁主辅冲突; D.VA 自毁会下机甲且高爆伤, 改走矩阵流。
#!define BOSS_NO_ULT_HEROES [Hero.ECHO, Hero.DVA, Hero.ROADHOG, Hero.SOLDIER, Hero.SOJOURN, Hero.BASTION, Hero.PHARAH]
#!define bossUltRange(hero) (20 if hero == Hero.WIDOWMAKER else 18 if hero == Hero.MEI else 15 if hero == Hero.KIRIKO else 14 if hero in [Hero.JUNKER_QUEEN, Hero.JUNO, Hero.ILLARI, Hero.MERCY, Hero.CASSIDY, Hero.ASHE, Hero.HANZO, Hero.FREJA, Hero.DOOMFIST] else 13 if hero == Hero.ZARYA else 12 if hero in [Hero.ANA, Hero.BAPTISTE, Hero.SOMBRA, Hero.SIGMA, Hero.GENJI] else 9 if hero in [Hero.RAMATTRA, Hero.REAPER, Hero.ORISA] else 10)
#!define bossThrottle(hero) (1 if hero == Hero.JUNKER_QUEEN else (0.8 if hero == Hero.RAMATTRA else (0.6 if hero == Hero.MEI else 0.8)))

#!define waveGrowthIndex() (zombieCurrentWave() - 1)
#!define zombieWaveHealthBonusPercent() (8 * waveGrowthIndex() + 0.7 * waveGrowthIndex() * waveGrowthIndex())
#!define zombieWaveDamageBonusPercent() (3.5 * waveGrowthIndex() + 0.35 * waveGrowthIndex() * waveGrowthIndex())
#!define ZOMBIE_WAVE_MITIGATION_CAP 25
#!define zombieWaveMitigationPercent() min(waveGrowthIndex(), ZOMBIE_WAVE_MITIGATION_CAP)

#!define feskaCardPosition(x, y) (localPlayer.getEyePosition() + 30 * (x * worldVector(Vector.LEFT, localPlayer, Transform.ROTATION) + y * directionFromAngles(localPlayer.getHorizontalFacingAngle(), localPlayer.getVerticalFacingAngle() - 90) + 3 * localPlayer.getFacingDirection()))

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
playervar Transmuted_Tech_Ids
# 下标 0 普通生命, 1 护甲, 2 护盾, 3 合计。初始化与换英雄时读取工坊实际属性。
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
playervar Candidate_Upgrade_Ids
playervar Selected_Card_Index
playervar Card_Rerolled_Flags
playervar Is_Card_Panel_Visible
playervar Current_Choice_Kind
playervar Chosen_Upgrade_Id
playervar Is_Choice_Locked
playervar Restored_For_Hero
playervar Needs_Stat_Restore
playervar Armor_Health_Pool
playervar Elimination_Baseline
playervar Heartsteel_Flat_Health
playervar Heartsteel_Health_Pool
playervar Victory_Will_Used_This_Wave
playervar Is_Alone
playervar Is_Spawning_Derived_Damage
playervar Is_Berserk
playervar Is_Berserk_Guard_Armed
playervar Heartsteel_Stacks
playervar Tech_Effect_Ids
# 共享无敌特效: 可见性由 Invincible_Effect_Until 时间戳持续重估(胜利意志、神圣光辉及后续无敌科技共用)。
# Invincible_Effect_Ids 按顺序存 [视觉句柄, 音效句柄]: 视觉每个玩家建一份, 音效只给拥有无敌科技的玩家补建。
playervar Invincible_Effect_Until
playervar Invincible_Effect_Ids
playervar Temp_Pool_Ids
playervar Temp_Pool_Handles
playervar Temp_Pool_Expire_At
playervar Missing_Health_Percent
playervar Is_Resolute
playervar Resolute_Until
playervar Melee_Combo_Stacks
playervar Melee_Combo_Expires_At
playervar Is_Close_Guard
playervar Bloodbath_Next_At
playervar Ammo_Before_Hit
playervar Methodical_Ammo_Before_Hit
playervar Dharma_Orb_Id
playervar Seen_Tech_Ids
playervar Zombie_Health_Applied_Hero
playervar Zombie_Health_Applied_Percent
playervar Zombie_Health_Applied_Wave
playervar Tech_Pool_Base
playervar Tech_Pool_Base_Hero
# 冷却只会随时间下降, 读数变大即判定为新一次施放, 归零即本次冷却结束。
playervar Cooldown_Last_Seen
playervar Cooldown_Applied
playervar Cooldown_Probe
playervar Choice_Sound_Effect_Id
playervar Choice_Sound_Until
# 裁决使: 对生命值低于 30% 的敌人增伤的伤害调整句柄。
playervar Judgment_Modification_Id
playervar Is_Armor_Impact_Armed
playervar Is_Mercy_Strike_Armed
playervar Giant_Slayer_Modification_Id
playervar Is_Third_Person
# 炼狱熔硫: [目标列表, 层数列表, 到期时间列表, 下次可叠层时间列表] 四列子数组, 只占 1 个玩家变量槽。
playervar Conduit_Data
# 小 BOSS 标记与状态: 走 BOSS 专属移动/技能循环; 坦克护甲池句柄; 卢西奥是否已固定站位; 备战阶段防位移锚点。
playervar Is_Boss
playervar Boss_Armor_Pool
playervar Boss_Anchored
playervar Boss_Target_Player
playervar Boss_Target_Distance
playervar Boss_Regen_HoT_Id
playervar Boss_Prep_Anchor
# 修改版英雄基础血量标记; 一旦置位不随死亡/换英雄/波次清除。
playervar Is_Modified_Version
# 条件触发的 BOSS 周期规则下次允许执行的时间: 目标缓存每 0.2 秒刷新, 英雄模式沿用各模式原轮询间隔。
playervar Boss_Target_Next_At
playervar Boss_Pattern_Next_At
