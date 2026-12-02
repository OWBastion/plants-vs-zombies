#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_RADIANT ["神圣光辉", "每 10 秒为 15 米内的全体友方提供 2.5 秒无敌效果", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, abilityIconString(Hero.MERCY, Button.ULTIMATE), []]

playervar Radiant_Dome_Id
playervar Radiant_Dome_End
playervar Radiant_Sound_Id
playervar Radiant_Sound_End

rule "Feska - Radiant light":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.RADIANT in eventPlayer.Owned_Tech_Ids

    # 进攻期间每 10 秒一轮; 持有者中途死亡则本规则中止, 不补发。
    wait(10, Wait.ABORT_WHEN_FALSE)
    # 15 米内所有友方(含持有者)获得 2.5 秒无敌。setStatusEffect 只叠加时长,
    # 不会清除其他来源的无敌; 不要求视线, 与卡面"15 米内所有友方"一致。
    Player_List = getLivingPlayers(Team.2).filter(lambda player: not player.isDummy() and distance(player, eventPlayer) <= 15)
    Player_List.setStatusEffect(eventPlayer, Status.INVINCIBLE, 2.5)
    # 护盾罩挂在每个受保护者身上, 半径 1 与原生无敌罩一致; 音效只播一次, 半径覆盖光环范围。
    # 两个资源都只有常驻实体形态, 时长按 2.5 秒挂上, 由清理规则销毁。
    for Loop_Index in range(len(Player_List)):
        Target_Player = Player_List[Loop_Index]
        if Target_Player.Radiant_Dome_Id != 0:
            destroyEffect(Target_Player.Radiant_Dome_Id)
        createEffect(getPlayers(Team.2), Effect.BAPTISTE_IMMORTALITY_FIELD_PROTECTED, Color.YELLOW, Target_Player, 1, EffectReeval.POSITION_AND_RADIUS)
        Target_Player.Radiant_Dome_Id = getLastCreatedEntity()
        Target_Player.Radiant_Dome_End = getTotalTimeElapsed() + 2.5
    if eventPlayer.Radiant_Sound_Id != 0:
        destroyEffect(eventPlayer.Radiant_Sound_Id)
    createEffect(getAllPlayers(), Effect.BAPTISTE_IMMORTALITY_FIELD_PROTECTED_SOUND, Color.WHITE, eventPlayer, 15, EffectReeval.NONE)
    eventPlayer.Radiant_Sound_Id = getLastCreatedEntity()
    eventPlayer.Radiant_Sound_End = getTotalTimeElapsed() + 2.5
    if ruleCondition:
        loop()


rule "Feska - Radiant light cleanup":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.Radiant_Dome_End > 0 or eventPlayer.Radiant_Sound_End > 0

    # 阵亡、换英雄或波次结束时提前收, 避免常驻实体残留。
    if eventPlayer.Radiant_Dome_End > 0 and (not eventPlayer.isAlive() or not isGameInProgress() or getTotalTimeElapsed() >= eventPlayer.Radiant_Dome_End):
        destroyEffect(eventPlayer.Radiant_Dome_Id)
        eventPlayer.Radiant_Dome_Id = 0
        eventPlayer.Radiant_Dome_End = 0
    if eventPlayer.Radiant_Sound_End > 0 and (not eventPlayer.isAlive() or not isGameInProgress() or getTotalTimeElapsed() >= eventPlayer.Radiant_Sound_End):
        destroyEffect(eventPlayer.Radiant_Sound_Id)
        eventPlayer.Radiant_Sound_Id = 0
        eventPlayer.Radiant_Sound_End = 0
