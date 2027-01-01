#!mainFile "../../../main.opy"

globalvar Radiant_Invincible_Until

#!define UPGRADE_ROW_RADIANT ["神圣光辉", "每 6 秒为 15 米内的全体友方提供 2.5 秒无敌效果", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Radiant light":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.RADIANT in eventPlayer.Owned_Tech_Ids

    wait(6, Wait.ABORT_WHEN_FALSE)
    # 15 米内所有友方(含持有者)获得 2.5 秒无敌。setStatusEffect 只叠加时长,
    # 不会清除其他来源的无敌; 不要求视线, 与卡面"15 米内所有友方"一致。
    # 群体无敌: 每个实际获得无敌的队友都要抬高自己的共享无敌特效时间戳, 否则只有持有者能看到特效。
    # 持有者自身也在列表内, 且只有科技拥有者才有音效句柄, 所以音效只在持有者身上播放。
    Player_List = getLivingPlayers(Team.2).filter(lambda player: not player.isDummy() and distance(player, eventPlayer) <= 15)
    Player_List.setStatusEffect(eventPlayer, Status.INVINCIBLE, 2.5)
    Radiant_Invincible_Until = getTotalTimeElapsed() + 2.5
    for Loop_Index in range(len(Player_List)):
        # 先比较再赋值: 不写 max(原值, ...), 避免 wright 生成工坊导入不接受的「修改玩家变量 → 较大」操作。
        if Radiant_Invincible_Until > Player_List[Loop_Index].Invincible_Effect_Until:
            Player_List[Loop_Index].Invincible_Effect_Until = Radiant_Invincible_Until
    if ruleCondition:
        loop()
