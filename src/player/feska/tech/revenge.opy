#!mainFile "../../../main.opy"

# 复仇: 每失去一名队友, +25% 增伤与 25% 全能吸血。
# 本模式进攻期间阵亡不会即时复活, 要到指定波次才批量复活, 因此"失去的队友"按当前阵亡队友数计算。
# 阵亡人数由队伍人数与存活人数现算, 不存状态。增伤走统一伤害修改器, 吸血在造成伤害事件里结算。
#!define UPGRADE_ROW_REVENGE ["复仇", "每失去一名队友：造成的伤害提高 25%，并获得 25% 全能吸血", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Revenge":
    @Event eachPlayer
    @Team 2
    @Condition isGameInProgress()
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.REVENGE in eventPlayer.Owned_Tech_Ids

    # 人数变化不产生事件, 低频重算; 修改器只在现算百分比与缓存不同时才重建。
    feskaRefreshMods()
    wait(0.5, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "Feska - Revenge lifesteal":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.REVENGE in eventPlayer.Owned_Tech_Ids
    @Condition feskaRevengeDeadTeammates() > 0
    @Condition eventDamage > 0
    @Condition eventPlayer.isAlive()
    @Condition not eventPlayer.Is_Berserk
    @Condition not eventPlayer.Is_Spawning_Derived_Damage

    # 派生伤害与狂战士禁疗期间不触发, 与屹立不倒同一套防御。
    heal(eventPlayer, null, eventDamage * FESKA_REVENGE_PER_TEAMMATE * feskaRevengeDeadTeammates() / 100)
