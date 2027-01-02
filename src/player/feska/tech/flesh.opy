#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_FLESH_REGENERATION ["血肉再生", "每 10 秒获得临时生命值：50～250（随波次成长）+ 5% 最大生命值", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Blood regeneration":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.FLESH_REGENERATION in eventPlayer.Owned_Tech_Ids

    wait(10, Wait.ABORT_WHEN_FALSE)
    Target_Player = eventPlayer
    Temp_Pool_Tag = Temp_Pool_Id.FLESH_REGENERATION
    feskaClearTempPoolsByTag()
    Temp_Pool_Amount = ceil(
        round(50 + 200 * min(max((Current_Wave - 1) / max((Total_Wave_Count - 1) / 2, 1), 0), 1))
        + (
            eventPlayer.Base_Max_Health * (100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100
            + eventPlayer.Heartsteel_Flat_Health
            + 25 * eventPlayer.Bonus_By_Stat[Stat_Bonus.ARMOR]
        ) * 0.05
    )
    Temp_Pool_Expire = 0
    feskaAddTempPool()
    playEffect(getPlayers(Team.2), DynamicEffect.MOIRA_FADE_REAPPEAR, Color.PURPLE, eventPlayer, 1)
    if ruleCondition:
        loop()
