#!mainFile "../../../main.opy"

# 生命值连续变化, 无法用事件触发, 只能低频重算; 0.25 秒一次, 且只在取整后的百分点变化时重建修改器。
#!define UPGRADE_ROW_INDOMITABLE ["不屈意志", "每损失 1% 生命值，获得 1% 伤害减免与 1% 增伤", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Indomitable":
    @Event eachPlayer
    @Team 2
    @Condition isGameInProgress()
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.INDOMITABLE in eventPlayer.Owned_Tech_Ids

    eventPlayer.Missing_Health_Percent = round(
        min(max(100 - 100 * eventPlayer.getHealth() / max(
            eventPlayer.Base_Max_Health * (100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100
            + eventPlayer.Heartsteel_Flat_Health
            + 25 * eventPlayer.Bonus_By_Stat[Stat_Bonus.ARMOR],
            1
        ), 0), 100)
    )
    feskaRefreshMods()
    wait(0.25, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "Feska - Indomitable cleanup":
    @Event playerDied
    @Team 2
    @Condition Tech_Id.INDOMITABLE in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.Missing_Health_Percent != 0

    eventPlayer.Missing_Health_Percent = 0
    feskaRefreshMods()
