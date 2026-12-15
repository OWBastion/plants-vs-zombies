#!mainFile "../../../main.opy"

# 质变：混沌: 从持有的科技里随机换掉一项, 数量不变。
# 抽法与潘多拉一致: 只在固定预置池 FESKA_PANDORA_TECH_POOL 里抽, 并排除当前持有的科技。
# 只撤销被换掉的那一项, 其余科技的状态(心之钢层数、冷却读数、生命池等)原样保留。
#!define UPGRADE_ROW_CHAOS ["质变：混沌", "随机将你持有的一项费斯卡科技变为随机科技\n数量不变，只从固定的预置池中抽取", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

def feskaChaosReplaceTech():
    @Name "Feska - Chaos replace tech"

    # 整队清护盾池会改写 Target_Player, 所以先存持有者; 被换掉的旧科技要用到撤销结束。
    Chaos_Owner = Target_Player
    Chaos_Old_Tech = random.choice(Chaos_Owner.Owned_Tech_Ids)

    # 退回旧科技的目录数值, 列与各自规则里的累加一一对应。
    Tech_Row_Cache = Upgrade_Catalog[Chaos_Old_Tech]
    Chaos_Owner.Bonus_By_Stat[Stat_Bonus.DAMAGE] -= Tech_Row_Cache[UPGRADE_COLUMN_DAMAGE]
    Chaos_Owner.Bonus_By_Stat[Stat_Bonus.HEALTH] -= Tech_Row_Cache[UPGRADE_COLUMN_HEALTH]
    Chaos_Owner.Bonus_By_Stat[Stat_Bonus.HEALING] -= Tech_Row_Cache[UPGRADE_COLUMN_HEALING]

    # 先移除旧科技: 保留科技的条件仍为真, 不会再次累加数值。
    Chaos_Owner.Owned_Tech_Ids = Chaos_Owner.Owned_Tech_Ids.filter(lambda upgrade: upgrade != Chaos_Old_Tech)

    # 单项撤销: 只清被换掉那一项的持久状态, 其他科技不受影响。
    if Chaos_Old_Tech == Tech_Id.HEARTSTEEL:
        if Chaos_Owner.Heartsteel_Health_Pool != null:
            removeHealthPool(Chaos_Owner.Heartsteel_Health_Pool)
        Chaos_Owner.Heartsteel_Health_Pool = null
        Chaos_Owner.Heartsteel_Flat_Health = 0
        Chaos_Owner.Heartsteel_Stacks = 0
        Chaos_Owner.Elimination_Baseline = 0
    if Chaos_Old_Tech == Tech_Id.DRAW_SWORD and Chaos_Owner.Sword_Range_Modification_Id != null:
        stopDamageModification(Chaos_Owner.Sword_Range_Modification_Id)
        Chaos_Owner.Sword_Range_Modification_Id = null
    if Chaos_Old_Tech == Tech_Id.BERSERK:
        Target_Player = Chaos_Owner
        feskaStopBerserk()
    if Chaos_Old_Tech == Tech_Id.VICTORY_WILL:
        Chaos_Owner.Victory_Will_Effect_End = 0
    if Chaos_Old_Tech == Tech_Id.LONE_WOLF:
        Chaos_Owner.Is_Alone = false
    if Chaos_Old_Tech == Tech_Id.RADIANT:
        Chaos_Owner.Radiant_Aura_Until = 0
    if Chaos_Old_Tech == Tech_Id.INDOMITABLE:
        Chaos_Owner.Missing_Health_Percent = 0
    if Chaos_Old_Tech == Tech_Id.RESOLUTE:
        Chaos_Owner.Is_Resolute = false
        Chaos_Owner.Resolute_Until = 0
    if Chaos_Old_Tech == Tech_Id.COOLDOWN_LOOP or Chaos_Old_Tech == Tech_Id.COOLDOWN_LOOP_GROWTH:
        # 冷却读数属于旧科技, 不清零会把新科技之后的第一次施放误判成冷却下降而重复压缩。
        Chaos_Owner.Cooldown_Last_Seen = [0, 0, 0, 0, 0]
        Chaos_Owner.Cooldown_Applied = [false, false, false, false, false]

    # 常驻特效实体没有来源标记, 只换其中一项时整体销毁后重建保留项, 新科技的特效由 feskaAcquireTech 补。
    if Chaos_Old_Tech in [Tech_Id.BERSERK, Tech_Id.VICTORY_WILL, Tech_Id.LONE_WOLF, Tech_Id.RADIANT]:
        for Loop_Index in range(len(Chaos_Owner.Tech_Effect_Ids)):
            destroyEffect(Chaos_Owner.Tech_Effect_Ids[Loop_Index])
        Chaos_Owner.Tech_Effect_Ids = []
        for Loop_Index in range(len(Chaos_Owner.Owned_Tech_Ids)):
            Granted_Tech_Id = Chaos_Owner.Owned_Tech_Ids[Loop_Index]
            Target_Player = Chaos_Owner
            feskaCreateTechEffect()

    # 临时生命池按旧科技的来源标签清理; 光子护盾是唯一卡, 被换掉时整队的盾都要清。
    if Chaos_Old_Tech == Tech_Id.SHIELD:
        Player_List = getPlayers(Team.2)
        for Loop_Index in range(len(Player_List)):
            Target_Player = Player_List[Loop_Index]
            Temp_Pool_Tag = Temp_Pool_Id.SHIELD
            feskaClearTempPoolsByTag()
        Target_Player = Chaos_Owner
    elif Chaos_Old_Tech == Tech_Id.FLESH_REGENERATION:
        Target_Player = Chaos_Owner
        Temp_Pool_Tag = Temp_Pool_Id.FLESH_REGENERATION
        feskaClearTempPoolsByTag()
    elif Chaos_Old_Tech == Tech_Id.REACTIVE:
        Target_Player = Chaos_Owner
        Temp_Pool_Tag = Temp_Pool_Id.REACTIVE
        feskaClearTempPoolsByTag()
    elif Chaos_Old_Tech == Tech_Id.STEADFAST:
        Target_Player = Chaos_Owner
        Temp_Pool_Tag = Temp_Pool_Id.STEADFAST
        feskaClearTempPoolsByTag()
    elif Chaos_Old_Tech == Tech_Id.PAINFUL_HEALING:
        Target_Player = Chaos_Owner
        Temp_Pool_Tag = Temp_Pool_Id.PAINFUL_HEALING
        feskaClearTempPoolsByTag()

    # 歌利亚/心之钢的体型按换后的持有列表重算。
    if Chaos_Old_Tech == Tech_Id.HEARTSTEEL or Chaos_Old_Tech == Tech_Id.GIANT:
        if Tech_Id.GIANT in Chaos_Owner.Owned_Tech_Ids:
            Chaos_Owner.startScalingSize(feskaGiantScale() + feskaHeartsteelScaleStep() * Chaos_Owner.Heartsteel_Stacks, false)
        elif Tech_Id.HEARTSTEEL in Chaos_Owner.Owned_Tech_Ids:
            Chaos_Owner.startScalingSize(1 + feskaHeartsteelScaleStep() * Chaos_Owner.Heartsteel_Stacks, false)
        else:
            Chaos_Owner.startScalingSize(1, false)

    # 攻击与技能启用状态复位后, 按仍持有的禁用类科技重放; 被换掉的禁用卡不再生效。
    if Chaos_Old_Tech in [Tech_Id.NO_ULTIMATE, Tech_Id.ULTIMATE_BOT, Tech_Id.ONE_PUNCH]:
        Target_Player = Chaos_Owner
        Chaos_Owner.setPrimaryFireEnabled(true)
        Chaos_Owner.setSecondaryFireEnabled(true)
        Chaos_Owner.setAbility1Enabled(true)
        Chaos_Owner.setAbility2Enabled(true)
        Chaos_Owner.setUltEnabled(true)
        if Tech_Id.ONE_PUNCH in Chaos_Owner.Owned_Tech_Ids:
            feskaApplyOnePunchAttackLocks()
        if Tech_Id.NO_ULTIMATE in Chaos_Owner.Owned_Tech_Ids:
            Chaos_Owner.setUltEnabled(false)
        if Tech_Id.ULTIMATE_BOT in Chaos_Owner.Owned_Tech_Ids:
            Chaos_Owner.setAbility1Enabled(false)
            Chaos_Owner.setAbility2Enabled(false)

    # 新科技只从固定池抽并排除当前持有(含刚换掉的旧科技), 所以一定与原科技不同。
    Granted_Tech_Id = random.choice(FESKA_PANDORA_TECH_POOL.filter(lambda upgrade: upgrade not in Chaos_Owner.Owned_Tech_Ids and upgrade != Chaos_Old_Tech))
    Target_Player = Chaos_Owner
    feskaAcquireTech()
    smallMessage(Chaos_Owner, "质变：混沌：{0}".format(Upgrade_Catalog[Granted_Tech_Id][UPGRADE_COLUMN_NAME]))
