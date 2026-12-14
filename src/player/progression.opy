#!mainFile "../main.opy"

def feskaRefreshMods():
    @Name "Feska - refresh damage modifiers"

    # 复仇增伤直接写在 feskaDamagePercent 里, 修改器开启 DMGPERCENT 重算, 人数变化自动生效。
    if eventPlayer.Damage_Modification_Id == null or eventPlayer.Damage_Modification_Percent != feskaDamagePercent(eventPlayer):
        if eventPlayer.Damage_Modification_Id != null:
            stopDamageModification(eventPlayer.Damage_Modification_Id)
        startDamageModification(getPlayers(Team.1), eventPlayer, feskaDamagePercent(eventPlayer), DamageReeval.RECEIVERS_DAMAGERS_AND_DMGPERCENT)
        eventPlayer.Damage_Modification_Id = getLastDamageModification()
        eventPlayer.Damage_Modification_Percent = feskaDamagePercent(eventPlayer)
    if feskaReceivedPercent(eventPlayer) >= 100:
        if eventPlayer.Received_Modification_Id != null:
            stopDamageModification(eventPlayer.Received_Modification_Id)
            eventPlayer.Received_Modification_Id = null
        eventPlayer.Received_Modification_Percent = 100
    elif eventPlayer.Received_Modification_Id == null or eventPlayer.Received_Modification_Percent != feskaReceivedPercent(eventPlayer):
        if eventPlayer.Received_Modification_Id != null:
            stopDamageModification(eventPlayer.Received_Modification_Id)
        startDamageModification(eventPlayer, getPlayers(Team.1), feskaReceivedPercent(eventPlayer), DamageReeval.RECEIVERS_DAMAGERS_AND_DMGPERCENT)
        eventPlayer.Received_Modification_Id = getLastDamageModification()
        eventPlayer.Received_Modification_Percent = feskaReceivedPercent(eventPlayer)


def feskaApplyUpgradeStats():
    @Name "Feska - apply upgrade stats"

    # 属性强化的累加值写进 Bonus_By_Stat 后调用这里, 保证只有一个属性写入点。
    # 科技那部分由 feskaRecountTechStats 从持有列表重算, 重放由 feskaReapplyTechState 负责。
    eventPlayer.setMaxHealth(feskaHealthPercent(eventPlayer))
    eventPlayer.setHealingDealt(100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALING])
    feskaRefreshMods()


def feskaStopBerserk():
    @Name "Feska - stop berserk"

    # 结束(波次切换/换英雄)时恢复正常生命口径与禁疗; 移动约束由对应阶段的规则恢复。
    if Target_Player.Is_Berserk == true:
        Target_Player.Is_Berserk = false
        Target_Player.setMaxHealth(feskaHealthPercent(Target_Player))
        Target_Player.setHealingReceived(100 + 10 * Target_Player.Bonus_By_Stat[Stat_Bonus.HEALING_RECEIVED])


def feskaApplyOnePunchAttackLocks():
    @Name "Feska - apply one punch attack locks"

    # 特判英雄的近身攻击就是主/副武器, 禁用对应按钮会连近身一起禁掉。
    if Target_Player.getHero() in FESKA_ONE_PUNCH_PRIMARY_MELEE_HEROES:
        Target_Player.setPrimaryFireEnabled(true)
    else:
        Target_Player.setPrimaryFireEnabled(false)
    if Target_Player.getHero() in FESKA_ONE_PUNCH_SECONDARY_MELEE_HEROES:
        Target_Player.setSecondaryFireEnabled(true)
    else:
        Target_Player.setSecondaryFireEnabled(false)
    Target_Player.setAbility1Enabled(false)
    Target_Player.setAbility2Enabled(false)
    Target_Player.setUltEnabled(false)
    Target_Player.setMeleeEnabled(true)


def feskaRefreshShields():
    @Name "Feska - refresh photon shields"

    if len(shieldTechHolders()) > 0:
        Player_List = getLivingPlayers(Team.2).filter(lambda player: not player.isDummy())
        for Loop_Index in range(len(Player_List)):
            Target_Player = Player_List[Loop_Index]
            feskaApplyShieldToPlayer()


def feskaBuildBasePool():
    @Name "Feska - build base tech pool"

    # 只依赖英雄的过滤在这里做一次, 结果按英雄缓存(Tech_Pool_Base_Hero);
    # 依赖本人已持有与他人持有状态的过滤仍在发牌时按当前局面做。
    Target_Player.Tech_Pool_Base = Tech_Catalog_Indexes.filter(lambda upgrade: Upgrade_Catalog[upgrade][UPGRADE_COLUMN_KIND] != UPGRADE_KIND_SKILL or Target_Player.getHero() in Upgrade_Catalog[upgrade][UPGRADE_COLUMN_HERO_POOL])
    if Target_Player.getHero() not in FESKA_BLOODBATH_HERO_POOL:
        Target_Player.Tech_Pool_Base = Target_Player.Tech_Pool_Base.filter(lambda upgrade: upgrade != Tech_Id.BLOODBATH)
    Target_Player.Tech_Pool_Base_Hero = Target_Player.getHero()


def feskaBuildPool():
    @Name "Feska - build candidate pool"

    # 换英雄或首次进入时补建静态抽池; 目录规则可能晚于玩家加入, 空池也视为未生成。
    if Target_Player.Tech_Pool_Base_Hero != Target_Player.getHero() or len(Target_Player.Tech_Pool_Base) == 0:
        feskaBuildBasePool()
    if Target_Player.Current_Choice_Kind == Choice_Kind.TECH:
        Target_Player.Candidate_Upgrade_Ids = Target_Player.Tech_Pool_Base.filter(lambda upgrade: upgrade not in Target_Player.Owned_Tech_Ids and upgrade not in Target_Player.Seen_Tech_Ids and not (upgrade == Tech_Id.NO_ULTIMATE and (Tech_Id.ULTIMATE_CHARGE in Target_Player.Owned_Tech_Ids or Tech_Id.FREEZE_ALL in Target_Player.Owned_Tech_Ids)) and not (upgrade in [Tech_Id.FREEZE_ALL, Tech_Id.ULTIMATE_CHARGE] and Tech_Id.NO_ULTIMATE in Target_Player.Owned_Tech_Ids))
        # 弹匣上限随英雄脚本变化, 不进静态抽池, 每次发牌按当前读数过滤。
        if Target_Player.getMaxAmmo(0) <= 0:
            Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade not in [Tech_Id.SILVER_BULLET, Tech_Id.METHODICAL])
        # 分两条独立的 filter: 嵌套 filter(宏里带 getPlayers().filter)会共用"当前数组元素", 结果不可靠。
        if len(shieldTechHolders()) > 0:
            Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade != Tech_Id.SHIELD)
        if len(feskaDharmaHolders()) > 0:
            Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade != Tech_Id.DHARMA)
        if feskaUltimateBotFull():
            Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade != Tech_Id.ULTIMATE_BOT)
        # 循环往复与无限循环往复互斥: 持有其一就不再发另一个。
        if Tech_Id.COOLDOWN_LOOP in Target_Player.Owned_Tech_Ids:
            Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade != Tech_Id.COOLDOWN_LOOP_GROWTH)
        if Tech_Id.COOLDOWN_LOOP_GROWTH in Target_Player.Owned_Tech_Ids:
            Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade != Tech_Id.COOLDOWN_LOOP)
        # 持有 0 项时潘多拉没有可重掷的对象, 整张卡是空的。
        if len(Target_Player.Owned_Tech_Ids) == 0:
            Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade != Tech_Id.PANDORA_BOX)
    else:
        Target_Player.Candidate_Upgrade_Ids = Stat_Catalog_Indexes


def feskaDealCards():
    @Name "Feska - deal cards"

    Target_Player.Selected_Card_Index = 0
    Target_Player.Card_Rerolled_Flags = [false, false, false]
    Target_Player.Is_Card_Panel_Visible = true
    if len(Target_Player.Owned_Tech_Ids) < MAX_TECH_COUNT and len(Target_Player.Owned_Tech_Ids) < feskaTechAllowance():
        Target_Player.Current_Choice_Kind = Choice_Kind.TECH
    elif len(Target_Player.Owned_Tech_Ids) == MAX_TECH_COUNT and Target_Player.Pending_Stat_Upgrade_Count > 0:
        Target_Player.Current_Choice_Kind = Choice_Kind.STAT_UPGRADE
    else:
        Target_Player.Current_Choice_Kind = Choice_Kind.NONE
    if Target_Player.Current_Choice_Kind != Choice_Kind.NONE:
        feskaBuildPool()
        if len(Target_Player.Candidate_Upgrade_Ids) < 3:
            Target_Player.Current_Choice_Kind = Choice_Kind.NONE
            Target_Player.Card_Upgrade_Ids = []
            Target_Player.Candidate_Upgrade_Ids = []
        else:
            # 一次抽出 6 张: 前 3 张上屏, 后 3 张留作本轮刷新预留, 刷新时不再重建抽池。
            Target_Player.Candidate_Upgrade_Ids = random.shuffle(Target_Player.Candidate_Upgrade_Ids)
            Target_Player.Card_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.slice(0, 3)
            Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.slice(3, 3)
            # 亮相即消耗: 三张牌立刻记入已出现集合, 之后不论是否选中都不会再被抽到。
            # 预留的 3 张没上屏, 不记入, 换出来时才记。
            if Target_Player.Current_Choice_Kind == Choice_Kind.TECH:
                for Loop_Index in range(3):
                    Target_Player.Seen_Tech_Ids.append(Target_Player.Card_Upgrade_Ids[Loop_Index])
            # 卡面上屏即播放纳米激素强化音效; 重发时先销毁旧实体, 不叠加。到期由清理规则负责。
            if Target_Player.Choice_Sound_Effect_Id != null:
                destroyEffect(Target_Player.Choice_Sound_Effect_Id)
            createEffect(Target_Player, Effect.ANA_NANO_BOOSTED_SOUND, Color.WHITE, Target_Player, 10, EffectReeval.NONE)
            Target_Player.Choice_Sound_Effect_Id = getLastCreatedEntity()
            Target_Player.Choice_Sound_Until = getTotalTimeElapsed() + 8


def feskaRecountTechStats():
    @Name "Feska - recount tech stats"

    # 科技带来的数值加成完全由持有列表推导: 先退掉上一份再加新的。
    # 属性强化累加在同一个 Bonus_By_Stat 里, 只让科技这份进出, 强化值不会被重掷抹掉。
    for Loop_Index in range(len(Target_Player.Bonus_By_Stat)):
        Target_Player.Bonus_By_Stat[Loop_Index] -= Target_Player.Tech_Bonus_By_Stat[Loop_Index]
        Target_Player.Tech_Bonus_By_Stat[Loop_Index] = 0
    for Loop_Index in range(len(Target_Player.Owned_Tech_Ids)):
        Recount_Tech_Row = Upgrade_Catalog[Target_Player.Owned_Tech_Ids[Loop_Index]]
        Target_Player.Tech_Bonus_By_Stat[Stat_Bonus.DAMAGE] += Recount_Tech_Row[UPGRADE_COLUMN_DAMAGE]
        Target_Player.Tech_Bonus_By_Stat[Stat_Bonus.HEALTH] += Recount_Tech_Row[UPGRADE_COLUMN_HEALTH]
        Target_Player.Tech_Bonus_By_Stat[Stat_Bonus.HEALING] += Recount_Tech_Row[UPGRADE_COLUMN_HEALING]
    for Loop_Index in range(len(Target_Player.Bonus_By_Stat)):
        Target_Player.Bonus_By_Stat[Loop_Index] += Target_Player.Tech_Bonus_By_Stat[Loop_Index]


def feskaReapplyTechState():
    @Name "Feska - reapply tech state"

    # 按当前持有列表与已算好的 Bonus 重放属性、按钮与生命池。换英雄/重生与潘多拉共用。
    # 不碰 Base_Max_Health: 只有真正换英雄才重新捕获英雄原始最大生命。
    # setMaxHealth 的参数是百分比, 不是生命点数; 点数口径见 feskaMaxHealth。
    Target_Player.setMaxHealth(feskaHealthPercent(Target_Player))
    if Tech_Id.GIANT in Target_Player.Owned_Tech_Ids or Tech_Id.HEARTSTEEL in Target_Player.Owned_Tech_Ids:
        Target_Player.startScalingSize((feskaGiantScale() if Tech_Id.GIANT in Target_Player.Owned_Tech_Ids else 1) + feskaHeartsteelScaleStep() * Target_Player.Heartsteel_Stacks, false)
    Target_Player.setHealingDealt(100 + Target_Player.Bonus_By_Stat[Stat_Bonus.HEALING])
    Target_Player.setHealingReceived(100 + 10 * Target_Player.Bonus_By_Stat[Stat_Bonus.HEALING_RECEIVED])
    if Tech_Id.NO_ULTIMATE in Target_Player.Owned_Tech_Ids:
        Target_Player.setUltEnabled(false)
    if Tech_Id.ULTIMATE_BOT in Target_Player.Owned_Tech_Ids:
        Target_Player.setAbility1Enabled(false)
        Target_Player.setAbility2Enabled(false)
    if Tech_Id.ONE_PUNCH in Target_Player.Owned_Tech_Ids:
        feskaApplyOnePunchAttackLocks()
    feskaApplyArmorPool()
    feskaApplyHeartsteelPool()
    feskaApplyShieldToPlayer()
    feskaRefreshMods()
    # 一板一眼: 重生/换英雄会回满弹匣, 这里立即压回 1; 常驻规则随后接手。
    if Tech_Id.METHODICAL in Target_Player.Owned_Tech_Ids:
        Target_Player.setAmmo(0, 1)


def feskaApplyTechSideEffects():
    @Name "Feska - apply tech side effects"

    # 获得科技时的一次性状态。发牌、质变与潘多拉都走这里, 因此必须可重复执行。
    # Granted_Tech_Id 是本次发到的科技, 是否仍持有看 Owned_Tech_Ids。
    if Granted_Tech_Id == Tech_Id.HEARTSTEEL:
        # 只统计获得该科技之后的消灭, 不追认此前累计的统计值。重掷后仍持有时基准已在,
        # 保留原有的击杀进度, 不把它重置到当前消灭数。
        if Target_Player.Elimination_Baseline == 0:
            Target_Player.Elimination_Baseline = Target_Player.getNumberOfElims()
    if Granted_Tech_Id == Tech_Id.DRAW_SWORD:
        # 范围修改器只能建一次并持句柄, 所以放在这里而不是常驻规则里:
        # 发牌与重掷都会挂上, 撤销时由 feskaRevokeTechState 停掉。
        startDamageModification(getPlayers(Team.1).filter(lambda player: distance(player, Target_Player) > 15), Target_Player, 0, DamageReeval.RECEIVERS_AND_DAMAGERS)
        Target_Player.Sword_Range_Modification_Id = getLastDamageModification()
    if Granted_Tech_Id == Tech_Id.BERSERK:
        createEffect(getPlayers(Team.2) if isGameInProgress() and Is_Attack_Phase and Target_Player.isAlive() and Target_Player.Is_Berserk else [], Effect.WINSTON_PRIMAL_RAGE, Color.RED, Target_Player, 1, EffectReeval.VISIBILITY)
        Target_Player.Tech_Effect_Ids.append(getLastCreatedEntity())
    if Granted_Tech_Id == Tech_Id.VICTORY_WILL:
        createEffect(getPlayers(Team.2) if isGameInProgress() and Target_Player.isAlive() and getTotalTimeElapsed() < Target_Player.Victory_Will_Effect_End and Target_Player.hasStatusEffect(Status.INVINCIBLE) else [], Effect.BAPTISTE_IMMORTALITY_FIELD_PROTECTED, Color.YELLOW, Target_Player, 1, EffectReeval.VISIBILITY)
        Target_Player.Tech_Effect_Ids.append(getLastCreatedEntity())
    if Granted_Tech_Id == Tech_Id.LONE_WOLF:
        createEffect(getPlayers(Team.2) if isGameInProgress() and Is_Attack_Phase and Target_Player.isAlive() and Target_Player.Is_Alone else [], Effect.MERCY_DAMAGE_BOOSTED, Color.BLUE, Target_Player, 1, EffectReeval.VISIBILITY)
        Target_Player.Tech_Effect_Ids.append(getLastCreatedEntity())
    if Granted_Tech_Id == Tech_Id.RADIANT:
        # 神圣光辉: 罩子与音效只在持有者身上各建一个, 靠 Radiant_Aura_Until 控制可见, 不重复创建销毁。
        createEffect(getPlayers(Team.2) if isGameInProgress() and Is_Attack_Phase and Target_Player.isAlive() and getTotalTimeElapsed() < Target_Player.Radiant_Aura_Until else [], Effect.BAPTISTE_IMMORTALITY_FIELD_PROTECTED, Color.YELLOW, Target_Player, 15, EffectReeval.VISIBILITY)
        Target_Player.Tech_Effect_Ids.append(getLastCreatedEntity())
        createEffect(getPlayers(Team.2) if isGameInProgress() and Is_Attack_Phase and Target_Player.isAlive() and getTotalTimeElapsed() < Target_Player.Radiant_Aura_Until else [], Effect.BAPTISTE_IMMORTALITY_FIELD_PROTECTED_SOUND, Color.YELLOW, Target_Player, 15, EffectReeval.VISIBILITY)
        Target_Player.Tech_Effect_Ids.append(getLastCreatedEntity())
    if Granted_Tech_Id == Tech_Id.SHIELD:
        # 护盾按持有者属性给全队, 必须整队重发。该子程序会改写 Target_Player, 所以放最后。
        feskaRefreshShields()


def feskaRevokeTechState():
    @Name "Feska - revoke tech state"

    # 撤销全部科技带来的持久状态, 供潘多拉整体重掷。属性强化(含护甲池)不受影响。
    # 心之钢还在新列表里时由 Keep_Heartsteel 保留已积累的层数、点数与消灭基准。
    if not Keep_Heartsteel:
        if Target_Player.Heartsteel_Health_Pool != null:
            removeHealthPool(Target_Player.Heartsteel_Health_Pool)
        Target_Player.Heartsteel_Health_Pool = null
        Target_Player.Heartsteel_Flat_Health = 0
        Target_Player.Heartsteel_Stacks = 0
        Target_Player.Elimination_Baseline = 0
    if Target_Player.Sword_Range_Modification_Id != null:
        stopDamageModification(Target_Player.Sword_Range_Modification_Id)
        Target_Player.Sword_Range_Modification_Id = null
    for Loop_Index in range(len(Target_Player.Tech_Effect_Ids)):
        destroyEffect(Target_Player.Tech_Effect_Ids[Loop_Index])
    Target_Player.Tech_Effect_Ids = []
    Target_Player.Radiant_Aura_Until = 0
    Target_Player.Victory_Will_Effect_End = 0
    # 不屈意志与一夫当关的常驻值由各自规则维护, 科技移除后不再有人改写: 必须显式清零。
    if Target_Player.Missing_Health_Percent != 0:
        Target_Player.Missing_Health_Percent = 0
    if Target_Player.Is_Alone:
        Target_Player.Is_Alone = false
    if Target_Player.Is_Resolute:
        Target_Player.Is_Resolute = false
        Target_Player.Resolute_Until = 0
    feskaStopBerserk()
    feskaClearAllTempPools()
    # 攻击与技能启用状态回到基础, 由新列表重新禁用; 近身攻击本来是常开的, 不额外处理。
    Target_Player.setPrimaryFireEnabled(true)
    Target_Player.setSecondaryFireEnabled(true)
    Target_Player.setAbility1Enabled(true)
    Target_Player.setAbility2Enabled(true)
    Target_Player.setUltEnabled(true)
    Target_Player.startScalingSize(1, false)
    # 冷却读数属于旧科技, 重掷后按新持有状态重新扫描, 否则第一次施放会被误判成冷却下降。
    Target_Player.Cooldown_Last_Seen = [0, 0, 0, 0, 0]
    Target_Player.Cooldown_Applied = [false, false, false, false, false]
    # 一板一眼/银质子弹的命中弹量缓存: 旧值会让重掷后的第一次命中多结算一次加成。
    Target_Player.Ammo_Before_Hit = 0
    Target_Player.Methodical_Ammo_Before_Hit = 0
    # 光子护盾被重掷掉时, 全队身上本来源的护盾池必须一起清掉, 否则会一直留着;
    # 仍持有时由 feskaReapplyTechState 重发。这个循环会改写 Target_Player, 调用方要重设。
    if Tech_Id.SHIELD in Target_Player.Owned_Tech_Ids and Tech_Id.SHIELD not in Rolled_Tech_Ids:
        Player_List = getPlayers(Team.2)
        for Loop_Index in range(len(Player_List)):
            Target_Player = Player_List[Loop_Index]
            Temp_Pool_Tag = Temp_Pool_Id.SHIELD
            feskaClearTempPoolsByTag()


def feskaApplyTechGain():
    @Name "Feska - apply tech gain"

    # 获得一项科技的唯一入口: 持有列表、数值加成、属性与一次性状态一起更新。
    Target_Player.Owned_Tech_Ids.append(Granted_Tech_Id)
    feskaRecountTechStats()
    feskaReapplyTechState()
    feskaApplyTechSideEffects()


rule "Feska - Initialize player":
    @Event eachPlayer
    @Team 2
    @Condition not eventPlayer.isDummy()
    @Condition not eventPlayer.Is_Initialized

    eventPlayer.Owned_Tech_Ids = []
    eventPlayer.Seen_Tech_Ids = []
    eventPlayer.Bonus_By_Stat = [0, 0, 0, 0, 0, 0, 0, 0]
    eventPlayer.Tech_Bonus_By_Stat = [0, 0, 0, 0, 0, 0, 0, 0]
    # 首次生成时没有任何本模式生命池与 setMaxHealth 修改, 读取到的就是英雄原始最大生命。
    eventPlayer.Base_Max_Health = eventPlayer.getMaxHealth()
    eventPlayer.Card_Upgrade_Ids = []
    eventPlayer.Candidate_Upgrade_Ids = []
    # 加入时预生成静态抽池, 首次发牌只叠加随局面变化的过滤。
    eventPlayer.Tech_Pool_Base = []
    eventPlayer.Tech_Pool_Base_Hero = null
    eventPlayer.Cooldown_Last_Seen = [0, 0, 0, 0, 0]
    eventPlayer.Cooldown_Applied = [false, false, false, false, false]
    eventPlayer.Pending_Stat_Upgrade_Count = 0
    eventPlayer.Taken_Stat_Upgrade_Count = 0
    eventPlayer.Current_Choice_Kind = Choice_Kind.NONE
    eventPlayer.Chosen_Upgrade_Id = null
    eventPlayer.Is_Card_Panel_Visible = true
    eventPlayer.Is_Choice_Locked = false
    eventPlayer.Selected_Card_Index = 0
    eventPlayer.Card_Rerolled_Flags = [false, false, false]
    eventPlayer.Restored_For_Hero = eventPlayer.getHero()
    eventPlayer.Needs_Stat_Restore = false
    eventPlayer.Choice_Sound_Effect_Id = null
    eventPlayer.Choice_Sound_Until = 0
    eventPlayer.Armor_Health_Pool = null
    eventPlayer.Elimination_Baseline = 0
    eventPlayer.Heartsteel_Flat_Health = 0
    eventPlayer.Heartsteel_Stacks = 0
    eventPlayer.Heartsteel_Health_Pool = null
    eventPlayer.Temp_Pool_Ids = []
    eventPlayer.Temp_Pool_Handles = []
    eventPlayer.Temp_Pool_Expire_At = []
    eventPlayer.Victory_Will_Used_This_Wave = false
    eventPlayer.Victory_Will_Effect_End = 0
    eventPlayer.Tech_Effect_Ids = []
    eventPlayer.Missing_Health_Percent = 0
    eventPlayer.Is_Resolute = false
    eventPlayer.Resolute_Until = 0
    eventPlayer.Bloodbath_Next_At = 0
    eventPlayer.Ammo_Before_Hit = 0
    eventPlayer.Methodical_Ammo_Before_Hit = 0
    eventPlayer.Is_Alone = false
    eventPlayer.Is_Spawning_Derived_Damage = false
    eventPlayer.Is_Berserk = false
    eventPlayer.Is_Berserk_Guard_Armed = false
    eventPlayer.Damage_Modification_Id = null
    eventPlayer.Received_Modification_Id = null
    eventPlayer.Sword_Range_Modification_Id = null
    eventPlayer.Damage_Modification_Percent = 0
    eventPlayer.Received_Modification_Percent = 100
    feskaRefreshMods()
    Target_Player = eventPlayer
    feskaBuildBasePool()
    eventPlayer.Is_Initialized = true


rule "Feska - Release player modifier":
    @Event playerLeft
    @Team 2
    @Condition eventPlayer.Is_Initialized

    if eventPlayer.Damage_Modification_Id != null:
        stopDamageModification(eventPlayer.Damage_Modification_Id)
    if eventPlayer.Received_Modification_Id != null:
        stopDamageModification(eventPlayer.Received_Modification_Id)
    if eventPlayer.Sword_Range_Modification_Id != null:
        stopDamageModification(eventPlayer.Sword_Range_Modification_Id)
    if eventPlayer.Choice_Sound_Effect_Id != null:
        destroyEffect(eventPlayer.Choice_Sound_Effect_Id)
        eventPlayer.Choice_Sound_Effect_Id = null
    eventPlayer.Damage_Modification_Id = null
    eventPlayer.Received_Modification_Id = null
    eventPlayer.Sword_Range_Modification_Id = null
    for Loop_Index in range(len(eventPlayer.Tech_Effect_Ids)):
        destroyEffect(eventPlayer.Tech_Effect_Ids[Loop_Index])
    eventPlayer.Tech_Effect_Ids = []
    if Tech_Id.SHIELD in eventPlayer.Owned_Tech_Ids:
        # 持有者离场则科技失效: 清掉其他玩家身上本来源的护盾池, 不留常驻残血池。
        # 这里的外层循环用 Loop_Index, 池表子程序内部用 Pool_Index, 两者不会互相覆盖。
        Player_List = getPlayers(Team.2)
        for Loop_Index in range(len(Player_List)):
            Target_Player = Player_List[Loop_Index]
            Temp_Pool_Tag = Temp_Pool_Id.SHIELD
            feskaClearTempPoolsByTag()
    if Tech_Id.DHARMA in eventPlayer.Owned_Tech_Ids:
        # 光环中心离场: 句柄由 "Feska - Dharma aura" 的状态差分停掉, 这里只把中心置空。
        Dharma_Mod_Owner = null


rule "Feska - Offer upgrade":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.Is_Initialized
    @Condition isGameInProgress()
    @Condition not Is_Attack_Phase
    @Condition not eventPlayer.Is_Choice_Locked
    @Condition eventPlayer.Current_Choice_Kind == Choice_Kind.NONE
    @Condition (
        len(eventPlayer.Owned_Tech_Ids) < min(MAX_TECH_COUNT, feskaTechAllowance())
        or (len(eventPlayer.Owned_Tech_Ids) == MAX_TECH_COUNT and eventPlayer.Pending_Stat_Upgrade_Count > 0)
    )

    Target_Player = eventPlayer
    feskaDealCards()


rule "Feska - Toggle selection":
    @Event eachPlayer
    @Team 2
    @Condition not eventPlayer.Is_Choice_Locked
    @Condition eventPlayer.Current_Choice_Kind != Choice_Kind.NONE
    @Condition eventPlayer.isHoldingButton(Button.INTERACT)

    eventPlayer.Is_Card_Panel_Visible = not eventPlayer.Is_Card_Panel_Visible


rule "Feska - Next card":
    @Event eachPlayer
    @Team 2
    @Condition not eventPlayer.Is_Choice_Locked
    @Condition eventPlayer.Current_Choice_Kind != Choice_Kind.NONE
    @Condition eventPlayer.Is_Card_Panel_Visible
    @Condition eventPlayer.isHoldingButton(Button.MELEE)

    eventPlayer.Selected_Card_Index = (eventPlayer.Selected_Card_Index + 1) % 3


rule "Feska - Reroll card":
    @Event eachPlayer
    @Team 2
    @Condition not eventPlayer.Is_Choice_Locked
    @Condition eventPlayer.Current_Choice_Kind != Choice_Kind.NONE
    @Condition eventPlayer.Is_Card_Panel_Visible
    @Condition eventPlayer.isHoldingButton(Button.RELOAD)

    if eventPlayer.Card_Rerolled_Flags[eventPlayer.Selected_Card_Index]:
        smallMessage(eventPlayer, "这张卡已刷新过")
    else:
        # 刷新从发牌时的预留里取, 不重建抽池; 期间被他人占满的限量科技直接丢弃。
        # 用定长 for + break: 预留最多 3 张, 循环天然有界。
        for Loop_Index in range(len(eventPlayer.Candidate_Upgrade_Ids)):
            if len(eventPlayer.Candidate_Upgrade_Ids) == 0 or not feskaTechQuotaFull(eventPlayer.Candidate_Upgrade_Ids[0]):
                break
            eventPlayer.Candidate_Upgrade_Ids = eventPlayer.Candidate_Upgrade_Ids.slice(1, len(eventPlayer.Candidate_Upgrade_Ids) - 1)
        if len(eventPlayer.Candidate_Upgrade_Ids) == 0:
            smallMessage(eventPlayer, "没有可刷新的卡")
            return
        eventPlayer.Card_Upgrade_Ids[eventPlayer.Selected_Card_Index] = eventPlayer.Candidate_Upgrade_Ids[0]
        eventPlayer.Candidate_Upgrade_Ids = eventPlayer.Candidate_Upgrade_Ids.slice(1, len(eventPlayer.Candidate_Upgrade_Ids) - 1)
        if eventPlayer.Current_Choice_Kind == Choice_Kind.TECH:
            eventPlayer.Seen_Tech_Ids.append(eventPlayer.Card_Upgrade_Ids[eventPlayer.Selected_Card_Index])
        eventPlayer.Card_Rerolled_Flags[eventPlayer.Selected_Card_Index] = true


rule "Feska - Replace taken unique card":
    @Event eachPlayer
    @Team 2
    @Condition not eventPlayer.Is_Choice_Locked
    @Condition eventPlayer.Current_Choice_Kind == Choice_Kind.TECH
    @Condition (
        (Tech_Id.SHIELD in eventPlayer.Card_Upgrade_Ids and len(shieldTechHolders()) > 0)
        or (Tech_Id.DHARMA in eventPlayer.Card_Upgrade_Ids and len(feskaDharmaHolders()) > 0)
        or (Tech_Id.ULTIMATE_BOT in eventPlayer.Card_Upgrade_Ids and feskaUltimateBotFull())
    )

    # 唯一/限量科技被其他玩家先选走后, 在场候选整体重发: 抽池过滤保证新卡里没有它,
    # 预留与刷新次数一并重置。逐张补位会重建抽池, 把本轮预留冲掉。
    Target_Player = eventPlayer
    feskaDealCards()


rule "Feska - Confirm card":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.isAlive()
    @Condition not eventPlayer.Is_Choice_Locked
    @Condition eventPlayer.Current_Choice_Kind != Choice_Kind.NONE
    @Condition eventPlayer.Is_Card_Panel_Visible
    @Condition eventPlayer.isHoldingButton(Button.CROUCH)

    # 确认期间上锁; 等待忽略条件, 结束后再核对按键, 防止松手后仍被确认。
    eventPlayer.Is_Choice_Locked = true
    wait(0.35, Wait.IGNORE_CONDITION)
    if not eventPlayer.isAlive() or not eventPlayer.isHoldingButton(Button.CROUCH):
        eventPlayer.Is_Choice_Locked = false
        return
    eventPlayer.Chosen_Upgrade_Id = eventPlayer.Card_Upgrade_Ids[eventPlayer.Selected_Card_Index]
    if eventPlayer.Current_Choice_Kind == Choice_Kind.TECH:
        if feskaUniqueTechTaken(eventPlayer.Chosen_Upgrade_Id):
            smallMessage(eventPlayer, "该科技已被其他玩家选走")
            eventPlayer.Current_Choice_Kind = Choice_Kind.NONE
            eventPlayer.Is_Card_Panel_Visible = true
            eventPlayer.Is_Choice_Locked = false
            return
        # 限量卡不发"被拦"提示: 名额在发牌后被占满就静默重开卡面, 由池过滤保证新卡里没有它。
        if eventPlayer.Chosen_Upgrade_Id == Tech_Id.ULTIMATE_BOT and feskaUltimateBotFull():
            Target_Player = eventPlayer
            eventPlayer.Is_Choice_Locked = false
            feskaDealCards()
            return
        if eventPlayer.Chosen_Upgrade_Id == Tech_Id.NO_ULTIMATE and (Tech_Id.ULTIMATE_CHARGE in eventPlayer.Owned_Tech_Ids or Tech_Id.FREEZE_ALL in eventPlayer.Owned_Tech_Ids):
            smallMessage(eventPlayer, "与已持有的科技冲突")
            eventPlayer.Current_Choice_Kind = Choice_Kind.NONE
            eventPlayer.Is_Card_Panel_Visible = true
            eventPlayer.Is_Choice_Locked = false
            return
        if (eventPlayer.Chosen_Upgrade_Id == Tech_Id.COOLDOWN_LOOP and Tech_Id.COOLDOWN_LOOP_GROWTH in eventPlayer.Owned_Tech_Ids) or (eventPlayer.Chosen_Upgrade_Id == Tech_Id.COOLDOWN_LOOP_GROWTH and Tech_Id.COOLDOWN_LOOP in eventPlayer.Owned_Tech_Ids):
            smallMessage(eventPlayer, "与已持有的科技冲突")
            eventPlayer.Current_Choice_Kind = Choice_Kind.NONE
            eventPlayer.Is_Card_Panel_Visible = true
            eventPlayer.Is_Choice_Locked = false
            return
        if eventPlayer.Chosen_Upgrade_Id == Tech_Id.CHAOS:
            # 质变：混沌: 本卡不占科技槽, 从当前可发科技里随机取一项直接持有。
            # 抽法与发牌共用同一套过滤(未持有、未出现、唯一/限量、英雄与弹药限制)。
            Target_Player = eventPlayer
            feskaBuildPool()
            Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade != Tech_Id.CHAOS and upgrade != Tech_Id.PANDORA_BOX)
            if len(Target_Player.Candidate_Upgrade_Ids) > 0:
                Granted_Tech_Id = random.choice(Target_Player.Candidate_Upgrade_Ids)
                feskaApplyTechGain()
                smallMessage(eventPlayer, "质变：混沌 → {0}".format(Upgrade_Catalog[Granted_Tech_Id][UPGRADE_COLUMN_NAME]))
            else:
                smallMessage(eventPlayer, "质变：混沌：已没有可获得的科技")
        elif eventPlayer.Chosen_Upgrade_Id == Tech_Id.PANDORA_BOX:
            # 潘多拉的魔盒: 持有数量不变, 整组替换为固定预置池里的随机科技。
            Rolled_Tech_Ids = random.shuffle(FESKA_PANDORA_TECH_POOL).slice(0, len(eventPlayer.Owned_Tech_Ids))
            Target_Player = eventPlayer
            # 心之钢仍在新列表里就保留已积累的层数与点数, 不给"同一项科技也被清零"的惩罚。
            Keep_Heartsteel = Tech_Id.HEARTSTEEL in Rolled_Tech_Ids
            feskaRevokeTechState()
            # 撤销末尾会遍历队伍清护盾池并改写 Target_Player, 这里必须重设回本人。
            Target_Player = eventPlayer
            Target_Player.Owned_Tech_Ids = Rolled_Tech_Ids
            feskaRecountTechStats()
            feskaReapplyTechState()
            # 循环用 Roll_Index: 副作用里的池表子程序会改写 Loop_Index / Pool_Index / Target_Player。
            for Roll_Index in range(len(eventPlayer.Owned_Tech_Ids)):
                Granted_Tech_Id = eventPlayer.Owned_Tech_Ids[Roll_Index]
                Target_Player = eventPlayer
                feskaApplyTechSideEffects()
                smallMessage(eventPlayer, "潘多拉：{0}".format(Upgrade_Catalog[Granted_Tech_Id][UPGRADE_COLUMN_NAME]))
        else:
            Granted_Tech_Id = eventPlayer.Chosen_Upgrade_Id
            Target_Player = eventPlayer
            feskaApplyTechGain()
    else:
        eventPlayer.Pending_Stat_Upgrade_Count -= 1
        eventPlayer.Taken_Stat_Upgrade_Count += 1
        # 属性强化可重复选择且没有"持有"状态, 无法用科技的条件触发, 只能在选牌处累加。
        eventPlayer.Bonus_By_Stat[Stat_Bonus.DAMAGE] += Upgrade_Catalog[eventPlayer.Chosen_Upgrade_Id][UPGRADE_COLUMN_DAMAGE]
        eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH] += Upgrade_Catalog[eventPlayer.Chosen_Upgrade_Id][UPGRADE_COLUMN_HEALTH]
        eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALING] += Upgrade_Catalog[eventPlayer.Chosen_Upgrade_Id][UPGRADE_COLUMN_HEALING]
        feskaApplyUpgradeStats()
    Target_Player = eventPlayer
    if eventPlayer.Chosen_Upgrade_Id == Stat_Upgrade_Id.ARMOR:
        eventPlayer.Bonus_By_Stat[Stat_Bonus.ARMOR] += 1
        feskaApplyArmorPool()
    elif eventPlayer.Chosen_Upgrade_Id == Stat_Upgrade_Id.DAMAGE_REDUCTION:
        eventPlayer.Bonus_By_Stat[Stat_Bonus.DAMAGE_REDUCTION] += 3
        feskaRefreshMods()
    elif eventPlayer.Chosen_Upgrade_Id == Stat_Upgrade_Id.HEALING:
        # 治疗强度: 造成治疗由目录列写入, 受到治疗每选一次 +10%。
        eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALING_RECEIVED] += 1
        eventPlayer.setHealingReceived(100 + 10 * eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALING_RECEIVED])
    Target_Player = eventPlayer
    smallMessage(eventPlayer, "已选择：{0}".format(Upgrade_Catalog[eventPlayer.Chosen_Upgrade_Id][UPGRADE_COLUMN_NAME]))
    eventPlayer.Card_Upgrade_Ids = []
    eventPlayer.Candidate_Upgrade_Ids = []
    eventPlayer.Current_Choice_Kind = Choice_Kind.NONE
    eventPlayer.Is_Card_Panel_Visible = false
    # 必须真正松开蹲才能确认下一次; 不设超时, 防止长按跨多次发牌连续误选积攒的奖励。
    waitUntil(not eventPlayer.isHoldingButton(Button.CROUCH))
    eventPlayer.Is_Choice_Locked = false
    eventPlayer.Is_Card_Panel_Visible = true


rule "Feska - Stop choice sound":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.Choice_Sound_Effect_Id != null
    @Condition getTotalTimeElapsed() >= eventPlayer.Choice_Sound_Until

    destroyEffect(eventPlayer.Choice_Sound_Effect_Id)
    eventPlayer.Choice_Sound_Effect_Id = null


rule "Feska - Restore stats on hero change or respawn":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.Is_Initialized
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.hasSpawned()
    @Condition eventPlayer.Restored_For_Hero != eventPlayer.getHero() or eventPlayer.Needs_Stat_Restore

    # 先清理本模式生命池: 生命池是否跨死亡/换英雄保留未在工坊文档中明确, 先移除再重建,
    # 避免旧池若保留下来导致每次重生多叠一层。
    if eventPlayer.Armor_Health_Pool != null:
        removeHealthPool(eventPlayer.Armor_Health_Pool)
    if eventPlayer.Heartsteel_Health_Pool != null:
        removeHealthPool(eventPlayer.Heartsteel_Health_Pool)
    eventPlayer.Armor_Health_Pool = null
    eventPlayer.Heartsteel_Health_Pool = null
    Target_Player = eventPlayer
    feskaClearAllTempPools()
    # 换英雄后工坊重置 setMaxHealth 百分比, 清理生命池后读到的 getMaxHealth() 即新英雄原始最大生命。
    if eventPlayer.Restored_For_Hero != eventPlayer.getHero():
        eventPlayer.Base_Max_Health = eventPlayer.getMaxHealth()
    eventPlayer.Restored_For_Hero = eventPlayer.getHero()
    eventPlayer.Needs_Stat_Restore = false
    eventPlayer.Is_Choice_Locked = false
    # 换英雄/重生会重置全部技能冷却, 旧的读数比新冷却大时会把第一次施放误判成"冷却下降"。
    eventPlayer.Cooldown_Last_Seen = [0, 0, 0, 0, 0]
    eventPlayer.Cooldown_Applied = [false, false, false, false, false]
    Target_Player = eventPlayer
    feskaStopBerserk()
    # 自由移动英雄重生后要解除油门而不是重新定点, 否则会原地卡死。
    if eventPlayer.getHero() in FREE_MOVE_HEROES:
        eventPlayer.clearStatusEffect(Status.ROOTED)
        eventPlayer.stopForcingThrottle()
    elif Is_Attack_Phase:
        eventPlayer.startForcingThrottle(0, 0.01, 0, 0.01, 0, 0.01)
    # 重生/换英雄会把英雄属性修改清掉, 属性、按钮与生命池一律按当前持有状态无条件重放。
    Target_Player = eventPlayer
    feskaReapplyTechState()


rule "Feska - Invalidate hero on death":
    @Event playerDied
    @Team 2

    eventPlayer.Needs_Stat_Restore = true
    eventPlayer.Is_Berserk = false
    eventPlayer.Is_Berserk_Guard_Armed = false
    eventPlayer.Is_Choice_Locked = false
    eventPlayer.Victory_Will_Effect_End = 0


rule "Feska - Wave start":
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase

    wait(0.016)
    getPlayers(Team.2).Victory_Will_Used_This_Wave = false
    feskaRefreshShields()


rule "Feska - Wave end cleanup":
    @Condition isGameInProgress()
    @Condition not Is_Attack_Phase

    Player_List = getPlayers(Team.2)
    for Loop_Index in range(len(Player_List)):
        Target_Player = Player_List[Loop_Index]
        feskaStopBerserk()
        # 血肉再生的池跨阶段没有意义, 准备阶段统一收掉, 进攻阶段由科技规则每 10 秒新增。
        Temp_Pool_Tag = Temp_Pool_Id.FLESH_REGENERATION
        feskaClearTempPoolsByTag()
        Player_List[Loop_Index].Victory_Will_Used_This_Wave = false


# 科技: 每个科技一个文件, 内含目录行宏(UPGRADE_ROW_*)与该科技的规则。
# include 顺序决定编译后的规则顺序, 所以有规则的科技按原规则顺序排列;
# 只有目录行、没有独立规则的科技不影响规则顺序, 统一放在前面。
#!include "feska/tech/brutal.opy"
#!include "feska/tech/giant.opy"
#!include "feska/tech/cannon.opy"
#!include "feska/tech/basics.opy"
#!include "feska/tech/sword.opy"
#!include "feska/tech/aidkit.opy"
#!include "feska/tech/crusader.opy"
#!include "feska/tech/lone.opy"
#!include "feska/tech/repair.opy"
#!include "feska/tech/battery.opy"
#!include "feska/tech/lifesteal.opy"
#!include "feska/tech/heartsteel.opy"
#!include "feska/tech/thorns.opy"
#!include "feska/tech/cooker.opy"
#!include "feska/tech/purge.opy"
#!include "feska/tech/ice.opy"
#!include "feska/tech/sniper.opy"
#!include "feska/tech/freeze_all.opy"
#!include "feska/tech/f5.opy"
#!include "feska/tech/flesh.opy"
#!include "feska/tech/tower.opy"
#!include "feska/tech/will.opy"
#!include "feska/tech/berserk.opy"
#!include "feska/tech/radiant.opy"
#!include "feska/tech/reactive.opy"
#!include "feska/tech/ignite.opy"
#!include "feska/tech/crit.opy"
#!include "feska/tech/ultloop.opy"
#!include "feska/tech/execute.opy"
#!include "feska/tech/steadfast.opy"
#!include "feska/tech/painful_healing.opy"
#!include "feska/tech/indomitable.opy"
#!include "feska/tech/resolute.opy"
#!include "feska/tech/knockdown.opy"
#!include "feska/tech/silver_bullet.opy"
#!include "feska/tech/dharma.opy"
#!include "feska/tech/death_rattle.opy"
#!include "feska/tech/unyielding.opy"
#!include "feska/tech/death_dance.opy"
#!include "feska/tech/methodical.opy"
#!include "feska/tech/ultimate_bot.opy"
#!include "feska/tech/judgment.opy"
#!include "feska/tech/bloodbath.opy"
#!include "feska/tech/cooldown_loop.opy"
#!include "feska/tech/revenge.opy"
#!include "feska/tech/one_punch.opy"
#!include "feska/tech/chaos.opy"
#!include "feska/tech/pandora.opy"


rule "Feska - Upgrade catalog":
    # 行序必须与 env/vars.opy 的 Tech_Id / Stat_Upgrade_Id 一致, 新条目只追加到末尾。
    Upgrade_Catalog = [
        UPGRADE_ROW_BRUTAL,
        UPGRADE_ROW_GIANT,
        UPGRADE_ROW_SELF_REPAIR,
        UPGRADE_ROW_LIFESTEAL,
        UPGRADE_ROW_THORNS,
        UPGRADE_ROW_PRESSURE_COOKER,
        UPGRADE_ROW_GLASS_CANNON,
        ["属性强化：伤害", "造成的伤害提高 8%", UPGRADE_KIND_STAT, 0, 1, 8, 0, 0, []],
        ["属性强化：生命", "最大生命值提高 12%", UPGRADE_KIND_STAT, 0, 1, 0, 12, 0, []],
        ["属性强化：治疗强度", "造成与受到的治疗提高 10%", UPGRADE_KIND_STAT, 0, 1, 0, 0, 10, []],
        ["属性强化：均衡", "伤害提高 4%，最大生命值提高 6%", UPGRADE_KIND_STAT, 0, 1, 4, 6, 0, []],
        ["属性强化：共鸣", "伤害提高 4%，造成的治疗效果提高 6%", UPGRADE_KIND_STAT, 0, 1, 4, 0, 6, []],
        ["属性强化：养护", "最大生命值提高 6%，造成的治疗效果提高 6%", UPGRADE_KIND_STAT, 0, 1, 0, 6, 6, []],
        UPGRADE_ROW_SOUL_PURGE,
        UPGRADE_ROW_ICE,
        UPGRADE_ROW_NO_ULTIMATE,
        UPGRADE_ROW_DRAW_SWORD,
        UPGRADE_ROW_SNIPER,
        UPGRADE_ROW_FREEZE_ALL,
        UPGRADE_ROW_ABILITY_REFRESH,
        UPGRADE_ROW_HEARTSTEEL,
        UPGRADE_ROW_SHIELD,
        UPGRADE_ROW_FLESH_REGENERATION,
        UPGRADE_ROW_HEALING_TOWER,
        UPGRADE_ROW_VICTORY_WILL,
        UPGRADE_ROW_ULTIMATE_CHARGE,
        UPGRADE_ROW_LONE_WOLF,
        ["属性强化：护甲", "永久获得 25 点可治疗护甲", UPGRADE_KIND_STAT, 0, 1, 0, 0, 0, []],
        ["属性强化：减伤", "受到的伤害降低 3%", UPGRADE_KIND_STAT, 0, 1, 0, 0, 0, []],
        UPGRADE_ROW_FIRST_AID_KIT,
        UPGRADE_ROW_RADIANT,
        UPGRADE_ROW_CRUSADER,
        UPGRADE_ROW_REACTIVE,
        UPGRADE_ROW_BERSERK,
        UPGRADE_ROW_IGNITE,
        UPGRADE_ROW_CRIT,
        UPGRADE_ROW_ULTIMATE_LOOP,
        UPGRADE_ROW_EXECUTE,
        # 后续批次, 只能追加在末尾。
        UPGRADE_ROW_STEADFAST,
        UPGRADE_ROW_PAINFUL_HEALING,
        UPGRADE_ROW_INDOMITABLE,
        UPGRADE_ROW_RESOLUTE,
        UPGRADE_ROW_KNOCKDOWN,
        UPGRADE_ROW_SILVER_BULLET,
        UPGRADE_ROW_DHARMA,
        UPGRADE_ROW_DEATH_RATTLE,
        UPGRADE_ROW_UNYIELDING,
        UPGRADE_ROW_DEATH_DANCE,
        UPGRADE_ROW_METHODICAL,
        UPGRADE_ROW_ULTIMATE_BOT,
        UPGRADE_ROW_JUDGMENT,
        UPGRADE_ROW_BLOODBATH,
        UPGRADE_ROW_COOLDOWN_LOOP,
        UPGRADE_ROW_COOLDOWN_LOOP_GROWTH,
        UPGRADE_ROW_REVENGE,
        UPGRADE_ROW_ONE_PUNCH,
        UPGRADE_ROW_CHAOS,
        UPGRADE_ROW_PANDORA_BOX
    ]
    Tech_Catalog_Indexes = []
    Stat_Catalog_Indexes = []
    for Loop_Index in range(len(Upgrade_Catalog)):
        if Upgrade_Catalog[Loop_Index][UPGRADE_COLUMN_ENABLED] != 1:
            continue
        if Upgrade_Catalog[Loop_Index][UPGRADE_COLUMN_KIND] == UPGRADE_KIND_STAT:
            Stat_Catalog_Indexes.append(Loop_Index)
        else:
            Tech_Catalog_Indexes.append(Loop_Index)


# 提示用 HUD 子文本(标题类 HUD 不渲染按键图标); 卡片用世界文本, 名字大、描述小, 不画边框。
rule "Feska - Selection HUD":
    hudSubheader(localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [], "选择费斯卡科技（{0}/4）".format(len(localPlayer.Owned_Tech_Ids) + 1) if localPlayer.Current_Choice_Kind == Choice_Kind.TECH else "属性强化（待选 {0} 次）".format(localPlayer.Pending_Stat_Upgrade_Count), HudPosition.TOP, 2, Color.YELLOW, HudReeval.VISIBILITY_AND_STRING)
    hudSubtext(localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [], "{0} 切换    长按 {1} 确认".format(inputBindingString(Button.MELEE), inputBindingString(Button.CROUCH)), HudPosition.TOP, 3, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    hudSubtext(localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [], "{0} 刷新    {1} 隐藏".format(inputBindingString(Button.RELOAD), inputBindingString(Button.INTERACT)), HudPosition.TOP, 4, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    createInWorldText(localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [], "▶ 【{0}】 ◀".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[0]][UPGRADE_COLUMN_NAME]) if localPlayer.Selected_Card_Index == 0 else "【{0}】".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[0]][UPGRADE_COLUMN_NAME]), feskaCardPosition(1.7, 0.4), 2.2, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR, Color.YELLOW if localPlayer.Selected_Card_Index == 0 else Color.WHITE, SpecVisibility.NEVER)
    createInWorldText(localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [], "{0}\n\n刷新 {1}/1".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[0]][UPGRADE_COLUMN_DESCRIPTION], 0 if localPlayer.Card_Rerolled_Flags[0] else 1), feskaCardPosition(1.7, -0.15), 1.1, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR, Color.YELLOW if localPlayer.Selected_Card_Index == 0 else Color.WHITE, SpecVisibility.NEVER)
    createInWorldText(localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [], "▶ 【{0}】 ◀".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[1]][UPGRADE_COLUMN_NAME]) if localPlayer.Selected_Card_Index == 1 else "【{0}】".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[1]][UPGRADE_COLUMN_NAME]), feskaCardPosition(0, 0.4), 2.2, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR, Color.YELLOW if localPlayer.Selected_Card_Index == 1 else Color.WHITE, SpecVisibility.NEVER)
    createInWorldText(localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [], "{0}\n\n刷新 {1}/1".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[1]][UPGRADE_COLUMN_DESCRIPTION], 0 if localPlayer.Card_Rerolled_Flags[1] else 1), feskaCardPosition(0, -0.15), 1.1, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR, Color.YELLOW if localPlayer.Selected_Card_Index == 1 else Color.WHITE, SpecVisibility.NEVER)
    createInWorldText(localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [], "▶ 【{0}】 ◀".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[2]][UPGRADE_COLUMN_NAME]) if localPlayer.Selected_Card_Index == 2 else "【{0}】".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[2]][UPGRADE_COLUMN_NAME]), feskaCardPosition(-1.7, 0.4), 2.2, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR, Color.YELLOW if localPlayer.Selected_Card_Index == 2 else Color.WHITE, SpecVisibility.NEVER)
    createInWorldText(localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [], "{0}\n\n刷新 {1}/1".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[2]][UPGRADE_COLUMN_DESCRIPTION], 0 if localPlayer.Card_Rerolled_Flags[2] else 1), feskaCardPosition(-1.7, -0.15), 1.1, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR, Color.YELLOW if localPlayer.Selected_Card_Index == 2 else Color.WHITE, SpecVisibility.NEVER)
