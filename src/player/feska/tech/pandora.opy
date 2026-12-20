#!mainFile "../../../main.opy"

# 潘多拉的魔盒: 把持有的全部科技整体换掉, 数量不变, 只从 FESKA_PANDORA_TECH_POOL(vars.opy)里抽。
# 抽取排除当前持有的科技("变为"即换掉), 因此不存在"保留旧科技"的二次结算:
# 数值只在这里退旧一份, 新科技的数值由它们自己的规则在下一帧累加。
#!define UPGRADE_ROW_PANDORA_BOX ["潘多拉的魔盒", "将你持有的所有费斯卡科技变为随机科技\n数量不变，只从固定的预置池中抽取", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

def feskaPandoraReroll():
    @Name "Feska - Pandora reroll"

    # 这个子程序里不能用 eventPlayer 系列取值(子程序没有事件上下文), 目标一律经 Target_Player 传。
    # 整队清护盾池会改写 Target_Player, 所以先把它存进 Pandora_Owner。
    Pandora_Owner = Target_Player
    Rolled_Tech_Ids = random.shuffle(FESKA_PANDORA_TECH_POOL.filter(lambda upgrade: upgrade not in Pandora_Owner.Owned_Tech_Ids)).slice(0, len(Pandora_Owner.Owned_Tech_Ids))

    # 光子护盾被换掉: 全队身上本来源的护盾池要一起清, 否则会一直留着。
    if Tech_Id.SHIELD in Pandora_Owner.Owned_Tech_Ids:
        Player_List = getPlayers(Team.2)
        for Loop_Index in range(len(Player_List)):
            Target_Player = Player_List[Loop_Index]
            Temp_Pool_Tag = Temp_Pool_Id.SHIELD
            feskaClearTempPoolsByTag()
        Target_Player = Pandora_Owner

    # 退回旧科技的数值贡献, 列与各自规则里的累加一一对应。
    for Loop_Index in range(len(Pandora_Owner.Owned_Tech_Ids)):
        Tech_Row_Cache = Upgrade_Catalog[Pandora_Owner.Owned_Tech_Ids[Loop_Index]]
        Pandora_Owner.Bonus_By_Stat[Stat_Bonus.DAMAGE] -= Tech_Row_Cache[UPGRADE_COLUMN_DAMAGE]
        Pandora_Owner.Bonus_By_Stat[Stat_Bonus.HEALTH] -= Tech_Row_Cache[UPGRADE_COLUMN_HEALTH]
        Pandora_Owner.Bonus_By_Stat[Stat_Bonus.HEALING] -= Tech_Row_Cache[UPGRADE_COLUMN_HEALING]

    # 撤销旧科技的持久状态。属性强化累加值与护甲强化池不受影响。
    if Pandora_Owner.Heartsteel_Health_Pool != null:
        removeHealthPool(Pandora_Owner.Heartsteel_Health_Pool)
    Pandora_Owner.Heartsteel_Health_Pool = null
    Pandora_Owner.Heartsteel_Flat_Health = 0
    Pandora_Owner.Heartsteel_Stacks = 0
    Pandora_Owner.Elimination_Baseline = 0
    if Pandora_Owner.Sword_Range_Modification_Id != null:
        stopDamageModification(Pandora_Owner.Sword_Range_Modification_Id)
        Pandora_Owner.Sword_Range_Modification_Id = null
    if Pandora_Owner.Judgment_Modification_Id != null:
        stopDamageModification(Pandora_Owner.Judgment_Modification_Id)
        Pandora_Owner.Judgment_Modification_Id = null
    for Loop_Index in range(len(Pandora_Owner.Tech_Effect_Ids)):
        destroyEffect(Pandora_Owner.Tech_Effect_Ids[Loop_Index])
    Pandora_Owner.Tech_Effect_Ids = []
    Pandora_Owner.Radiant_Aura_Until = 0
    Pandora_Owner.Victory_Will_Effect_End = 0
    # 这几个常驻值原本由各自科技的规则维护, 科技被换掉后没人再改写, 必须显式清零。
    Pandora_Owner.Missing_Health_Percent = 0
    Pandora_Owner.Is_Alone = false
    Pandora_Owner.Is_Resolute = false
    Pandora_Owner.Resolute_Until = 0
    Pandora_Owner.Is_Armor_Impact_Armed = false
    # 冷却读数属于旧科技, 不清零会把新科技之后的第一次施放误判成冷却下降而重复压缩。
    Pandora_Owner.Cooldown_Last_Seen = [0, 0, 0, 0, 0]
    Pandora_Owner.Cooldown_Applied = [false, false, false, false, false]
    Target_Player = Pandora_Owner
    feskaStopBerserk()
    feskaClearAllTempPools()
    Pandora_Owner.startScalingSize(1, false)
    # 攻击与技能启用状态回到基础, 由新持有列表的规则重新禁用。
    Pandora_Owner.setPrimaryFireEnabled(true)
    Pandora_Owner.setSecondaryFireEnabled(true)
    Pandora_Owner.setAbility1Enabled(true)
    Pandora_Owner.setAbility2Enabled(true)
    Pandora_Owner.setUltEnabled(true)
    Pandora_Owner.Owned_Tech_Ids = []
    Pandora_Owner.Transmuted_Tech_Flags = []
    # 逐项重新发牌: 数值由各自规则累加, 这里只补持有列表与一次性状态。
    Granted_Tech_Is_Transmuted = true
    for Roll_Index in range(len(Rolled_Tech_Ids)):
        Granted_Tech_Id = Rolled_Tech_Ids[Roll_Index]
        Target_Player = Pandora_Owner
        feskaAcquireTech()
        # 用存下的持有者发提示: 抽到光子护盾时整队重发会改写 Target_Player。
        smallMessage(Pandora_Owner, "潘多拉：{0}".format(Upgrade_Catalog[Granted_Tech_Id][UPGRADE_COLUMN_NAME]))
    Granted_Tech_Is_Transmuted = false
