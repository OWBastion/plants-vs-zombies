#!mainFile "../main.opy"

rule "Barrier - Eat Brain":
    @Event eachPlayer
    @Team 1
    @Condition not Debug_Enabled
    @Condition isGameInProgress()
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.isOnGround()
    # 无敌(备战阶段)或消散(PHASED_OUT)的僵尸不算进点; 全灭判负仍独立生效。
    @Condition (not eventPlayer.hasStatus(Status.INVINCIBLE) and not eventPlayer.hasStatus(Status.PHASED_OUT) and distance(eventPlayer, Brain_Positions[0]) <= 1) or getNumberOfLivingPlayers(Team.2) == 0

    wait(0.3, Wait.ABORT_WHEN_FALSE)
    if Endless_Enabled and Finished_Wave_Count >= Total_Wave_Count:
        declareTeamVictory(Team.2)
    else:
        declareTeamVictory(Team.1)


rule "Barrier - Win":
    @Condition not Debug_Enabled
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition Current_Wave == (ENDLESS_WAVE_LIMIT if Endless_Enabled else Total_Wave_Count)
    @Condition Wave_Attack_Time_Left == 0
    @Condition Boss_Player == null or not Boss_Player.hasSpawned()
    @Condition getTotalTimeElapsed() >= Boss_Revive_Until
    @Condition getNumberOfLivingPlayers(Team.2) > 0

    waitUntil(getNumberOfLivingPlayers(Team.1) == 0, 30)
    wait(1.5, Wait.ABORT_WHEN_FALSE)
    destroyAllDummies()
    declareTeamVictory(Team.2)
