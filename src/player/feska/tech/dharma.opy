#!mainFile "../../../main.opy"

# 不给每只僵尸挂易伤标记, 直接改伤害结算倍率: 一个持有者一个修改器句柄, 接收者用半径查询并每帧重估,
# 僵尸走进走出 15 米自动增删。与难度修改器乘算。
#!define FESKA_DHARMA_RADIUS 15
#!define FESKA_DHARMA_PERCENT 125
#!define UPGRADE_ROW_DHARMA ["佛法自然", "使 15 米内的敌人受到的伤害增加 25%", UPGRADE_KIND_TECH, 1, 1, 0, 0, 0, []]

rule "Feska - Dharma aura":
    @Event eachPlayer
    @Team 2
    @Condition isGameInProgress()
    @Condition len(getPlayers(Team.2).filter(lambda player: not player.isDummy() and Tech_Id.DHARMA in player.Owned_Tech_Ids)) > 0 or Dharma_Mod_Id != null

    Player_List = getPlayers(Team.2).filter(lambda player: not player.isDummy() and Tech_Id.DHARMA in player.Owned_Tech_Ids and player.isAlive())
    Dharma_Holder = Player_List[0] if len(Player_List) > 0 else null
    if Dharma_Holder != Dharma_Mod_Owner:
        if Dharma_Mod_Id != null:
            stopDamageModification(Dharma_Mod_Id)
            Dharma_Mod_Id = null
        Dharma_Mod_Owner = Dharma_Holder
        if Dharma_Mod_Owner != null:
            startDamageModification(getPlayersInRadius(Dharma_Mod_Owner, FESKA_DHARMA_RADIUS, Team.1, LosCheck.SURFACES), getPlayers(Team.2), FESKA_DHARMA_PERCENT, DamageReeval.RECEIVERS_DAMAGERS_AND_DMGPERCENT)
            Dharma_Mod_Id = getLastDamageModification()
    wait(0.25, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "Feska - Dharma orb":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition Tech_Id.DHARMA in eventPlayer.Owned_Tech_Ids
    @Condition getTotalTimeElapsed() >= Dharma_Orb_Next_At

    Dharma_Orb_Next_At = getTotalTimeElapsed() + 0.5
    Effect_Targets = getPlayersInRadius(eventPlayer, FESKA_DHARMA_RADIUS, Team.1, LosCheck.SURFACES).filter(lambda player: player.isAlive() and player.Dharma_Orb_Id == 0)
    for Loop_Index in range(len(Effect_Targets)):
        createEffect(getAllPlayers(), Effect.ZENYATTA_ORB_OF_DISCORD_TARGET, Color.PURPLE, Effect_Targets[Loop_Index], 0.3, EffectReeval.POSITION_AND_RADIUS)
        Effect_Targets[Loop_Index].Dharma_Orb_Id = getLastCreatedEntity()
    Effect_Targets = getPlayers(Team.1).filter(lambda player: player.Dharma_Orb_Id != 0 and (not player.isAlive() or distance(eventPlayer, player) > FESKA_DHARMA_RADIUS))
    for Loop_Index in range(len(Effect_Targets)):
        destroyEffect(Effect_Targets[Loop_Index].Dharma_Orb_Id)
        Effect_Targets[Loop_Index].Dharma_Orb_Id = 0
