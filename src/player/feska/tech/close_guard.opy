#!mainFile "../../../main.opy"

# 近身格挡: 3 米内有存活僵尸时受到的伤害降低 20%。
# 与一夫当关/坚韧/不屈意志同走 feskaReceivedPercent 的加算减伤, 统一封顶 90%。
#!define FESKA_CLOSE_GUARD_RADIUS 3
#!define UPGRADE_ROW_CLOSE_GUARD ["近身格挡", "3 米内有存活僵尸时，受到的伤害降低 20%", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, abilityIconString(Hero.REINHARDT, Button.SECONDARY_FIRE), []]

rule "Feska - Close guard":
    @Event eachPlayer
    @Team 2
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.CLOSE_GUARD in eventPlayer.Owned_Tech_Ids

    # 0.25 秒轮询一次范围; 状态变化时才重建受伤修改器。
    Player_List = getPlayersInRadius(eventPlayer, FESKA_CLOSE_GUARD_RADIUS, Team.1, LosCheck.SURFACES).filter(lambda player: player.isAlive())
    if eventPlayer.Is_Close_Guard != (len(Player_List) > 0):
        eventPlayer.Is_Close_Guard = len(Player_List) > 0
        feskaRefreshMods()
    wait(0.25, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "Feska - Close guard cleanup":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.Is_Close_Guard
    @Condition (not Is_Attack_Phase or not eventPlayer.isAlive())

    eventPlayer.Is_Close_Guard = false
    feskaRefreshMods()
