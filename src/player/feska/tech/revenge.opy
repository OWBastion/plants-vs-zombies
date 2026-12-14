#!mainFile "../../../main.opy"

# 复仇: 每失去一名队友, +25% 增伤与 25% 全能吸血。
# 阵亡人数 = 队伍人数 - 存活人数, 现算不存状态; 持有者存活时差值就是阵亡队友数。
# 增伤走统一伤害修改器, 吸血在造成伤害事件里结算。
#!define UPGRADE_ROW_REVENGE ["复仇", "每失去一名队友：造成的伤害提高 25%，并获得 25% 全能吸血", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Revenge":
    @Event playerDied
    @Team 2

    # 队友阵亡改变人数, 事件触发刷新所有存活持有者的伤害修改器; 复活路径由属性恢复规则刷新。
    feskaRefreshRevengeHolders()


rule "Feska - Revenge lifesteal":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.REVENGE in eventPlayer.Owned_Tech_Ids
    @Condition getNumberOfPlayers(Team.2) - getNumberOfLivingPlayers(Team.2) > 0
    @Condition eventDamage > 0
    @Condition eventPlayer.isAlive()
    @Condition not eventPlayer.Is_Berserk
    @Condition not eventPlayer.Is_Spawning_Derived_Damage

    # 派生伤害与狂战士禁疗期间不触发, 与屹立不倒同一套防御。
    heal(eventPlayer, null, eventDamage * 25 * (getNumberOfPlayers(Team.2) - getNumberOfLivingPlayers(Team.2)) / 100)
