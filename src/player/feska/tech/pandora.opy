#!mainFile "../../../main.opy"

# 数值只在这里退旧一份, 新科技的数值由它们自己的规则在下一帧累加。
#!define UPGRADE_ROW_PANDORA_BOX ["潘多拉的魔盒", "将你持有的所有费斯卡科技变为随机科技", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

def feskaPandoraReroll():
    @Name "Feska - Pandora reroll"

    # 这个子程序里不能用 eventPlayer 系列取值(子程序没有事件上下文), 目标一律经 Target_Player 传。
    Pandora_Owner = Target_Player
    Rolled_Tech_Ids = random.shuffle(FESKA_PANDORA_TECH_POOL.filter(lambda upgrade: upgrade not in Pandora_Owner.Owned_Tech_Ids and feskaTechHeroAllowed(Pandora_Owner.getHero(), upgrade))).slice(0, len(Pandora_Owner.Owned_Tech_Ids))

    if Tech_Id.SHIELD in Pandora_Owner.Owned_Tech_Ids:
        Player_List = getPlayers(Team.2)
        for Loop_Index in range(len(Player_List)):
            Target_Player = Player_List[Loop_Index]
            Temp_Pool_Tag = Temp_Pool_Id.SHIELD
            feskaClearTempPoolsByTag()
        Target_Player = Pandora_Owner

    for Loop_Index in range(len(Pandora_Owner.Owned_Tech_Ids)):
        Tech_Row_Cache = Upgrade_Catalog[Pandora_Owner.Owned_Tech_Ids[Loop_Index]]
        Pandora_Owner.Bonus_By_Stat[Stat_Bonus.DAMAGE] -= Tech_Row_Cache[UPGRADE_COLUMN_DAMAGE]
        Pandora_Owner.Bonus_By_Stat[Stat_Bonus.HEALTH] -= Tech_Row_Cache[UPGRADE_COLUMN_HEALTH]
        Pandora_Owner.Bonus_By_Stat[Stat_Bonus.HEALING] -= Tech_Row_Cache[UPGRADE_COLUMN_HEALING]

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
    if Pandora_Owner.Giant_Slayer_Modification_Id != null:
        stopDamageModification(Pandora_Owner.Giant_Slayer_Modification_Id)
        Pandora_Owner.Giant_Slayer_Modification_Id = null
    for Loop_Index in range(len(Pandora_Owner.Tech_Effect_Ids)):
        destroyEffect(Pandora_Owner.Tech_Effect_Ids[Loop_Index])
    Pandora_Owner.Tech_Effect_Ids = []
    Pandora_Owner.Radiant_Aura_Until = 0
    Pandora_Owner.Victory_Will_Effect_End = 0
    Pandora_Owner.Missing_Health_Percent = 0
    Pandora_Owner.Is_Alone = false
    Pandora_Owner.Is_Resolute = false
    Pandora_Owner.Resolute_Until = 0
    Pandora_Owner.Is_Armor_Impact_Armed = false
    Pandora_Owner.Is_Mercy_Strike_Armed = false
    Pandora_Owner.Cooldown_Last_Seen = [0, 0, 0, 0, 0]
    Pandora_Owner.Cooldown_Applied = [false, false, false, false, false]
    Target_Player = Pandora_Owner
    feskaStopBerserk()
    feskaClearAllTempPools()
    Pandora_Owner.startScalingSize(1, false)
    Pandora_Owner.setPrimaryFireEnabled(true)
    Pandora_Owner.setSecondaryFireEnabled(true)
    Pandora_Owner.setAbility1Enabled(true)
    Pandora_Owner.setAbility2Enabled(true)
    Pandora_Owner.setUltEnabled(true)
    Pandora_Owner.Owned_Tech_Ids = []
    Pandora_Owner.Transmuted_Tech_Ids = []
    Granted_Tech_Is_Transmuted = true
    for Roll_Index in range(len(Rolled_Tech_Ids)):
        Granted_Tech_Id = Rolled_Tech_Ids[Roll_Index]
        Target_Player = Pandora_Owner
        feskaAcquireTech()
        smallMessage(Pandora_Owner, "潘多拉：{0}".format(Upgrade_Catalog[Granted_Tech_Id][UPGRADE_COLUMN_NAME]))
    Granted_Tech_Is_Transmuted = false
