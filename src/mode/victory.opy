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


# 打完硬编码上限那一波也走这条: 停补位后清空僵尸即玩家胜利, 避免卡在最后一波里。
rule "Barrier - Win":
    @Condition not Debug_Enabled
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition Current_Wave == waveProgressionLimit()
    @Condition Wave_Attack_Time_Left == 0
    @Condition getNumberOfLivingPlayers(Team.1) == 0
    @Condition getNumberOfLivingPlayers(Team.2) > 0

    wait(1.5, Wait.ABORT_WHEN_FALSE)
    declareTeamVictory(Team.2)
