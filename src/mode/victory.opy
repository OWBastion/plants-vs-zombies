#!mainFile "../main.opy"

rule "Barrier - Eat Brain":
    @Event eachPlayer
    @Team 1
    @Condition not Debug_Enabled
    @Condition isGameInProgress()
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.isOnGround()
    @Condition distance(eventPlayer, Brain_Positions[0]) <= 1 or getNumberOfLivingPlayers(Team.2) == 0

    wait(0.3, Wait.ABORT_WHEN_FALSE)
    # 已打完设置的最大波次即视为达成胜利目标: 之后僵尸碰到脑子、玩家全部阵亡都算玩家胜利,
    # 因为超过设置波数的部分只是额外挑战, 不推翻已达成的胜利。
    if endlessGoalReached():
        declareTeamVictory(Team.2)
    else:
        declareTeamVictory(Team.1)


# 最后一波铃响后停补位, 残余僵尸与普通波次一样交给玩家清场;
# 清完(30 秒安全阀兜底)后再延迟 1.5 秒判玩家胜利。
rule "Barrier - Win":
    @Condition not Debug_Enabled
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition Current_Wave == waveProgressionLimit()
    @Condition Wave_Attack_Time_Left == 0
    @Condition getNumberOfLivingPlayers(Team.2) > 0

    waitUntil(getNumberOfLivingPlayers(Team.1) == 0, 30)
    wait(1.5, Wait.ABORT_WHEN_FALSE)
    destroyAllDummies()
    declareTeamVictory(Team.2)
