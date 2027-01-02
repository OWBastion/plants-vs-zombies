#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_HEARTSTEEL ["心之钢", "每参与消灭 20 次，体型增大 6%，并永久提升\n10~25（随波次成长）+ 3% 最大生命值", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Heartsteel":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.HEARTSTEEL in eventPlayer.Owned_Tech_Ids

    wait(8, Wait.ABORT_WHEN_FALSE)
    if eventPlayer.getNumberOfElims() < eventPlayer.Elimination_Baseline:
        eventPlayer.Elimination_Baseline = eventPlayer.getNumberOfElims()
    if eventPlayer.getNumberOfElims() - eventPlayer.Elimination_Baseline >= 20:
        eventPlayer.Elimination_Baseline += 20
        eventPlayer.Heartsteel_Flat_Health += round(
            round(10 + 15 * min(max((Current_Wave - 1) / max((Total_Wave_Count - 1) / 2, 1), 0), 1))
            + (
                eventPlayer.Base_Max_Health * (100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100
                + eventPlayer.Heartsteel_Flat_Health
                + 25 * eventPlayer.Bonus_By_Stat[Stat_Bonus.ARMOR]
            ) * 0.03
        )
        eventPlayer.Heartsteel_Stacks += 1
        eventPlayer.startScalingSize((2 if Tech_Id.GIANT in eventPlayer.Owned_Tech_Ids else 1) + 0.06 * eventPlayer.Heartsteel_Stacks, false)
        Target_Player = eventPlayer
        feskaApplyHeartsteelPool()
        playEffect(getPlayers(Team.2), DynamicEffect.WRECKING_BALL_PILEDRIVER_IMPACT, Color.ORANGE, eventPlayer, 2)
        smallMessage(eventPlayer, "心之钢：生命上限 +{0}".format(eventPlayer.Heartsteel_Flat_Health))
    if ruleCondition:
        loop()
