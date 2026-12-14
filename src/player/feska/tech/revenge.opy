#!mainFile "../../../main.opy"

# 复仇: 每失去一名队友, +25% 增伤与 25% 全能吸血。
# 本模式进攻期间阵亡不会即时复活, 要到指定波次才批量复活, 因此"失去的队友"按当前阵亡队友数计算。
# 增伤走统一伤害修改器(与一夫当关、不屈意志同一入口), 吸血在造成伤害事件里结算。
#!define UPGRADE_ROW_REVENGE ["复仇", "每失去一名队友：造成的伤害提高 25%，并获得 25% 全能吸血", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Revenge":
    @Event eachPlayer
    @Team 2
    @Condition isGameInProgress()
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.REVENGE in eventPlayer.Owned_Tech_Ids

    # 队伍 2 没有机器人, 持有者存活时阵亡列表里全是队友。
    if eventPlayer.Revenge_Dead_Teammates != len(getDeadPlayers(Team.2)):
        eventPlayer.Revenge_Dead_Teammates = len(getDeadPlayers(Team.2))
        feskaRefreshMods()
    wait(0.5, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "Feska - Revenge cleanup":
    @Event playerDied
    @Team 2
    @Condition Tech_Id.REVENGE in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.Revenge_Dead_Teammates != 0

    # 死亡期间不产出伤害, 清零避免复活瞬间带旧层数出手(低频规则随后重算)。
    eventPlayer.Revenge_Dead_Teammates = 0
    feskaRefreshMods()


rule "Feska - Revenge lifesteal":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.REVENGE in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.Revenge_Dead_Teammates > 0
    @Condition eventDamage > 0
    @Condition eventPlayer.isAlive()
    @Condition not eventPlayer.Is_Berserk
    @Condition not eventPlayer.Is_Spawning_Derived_Damage

    # 派生伤害与狂战士禁疗期间不触发, 与屹立不倒同一套防御。
    heal(eventPlayer, null, eventDamage * FESKA_REVENGE_PER_TEAMMATE * eventPlayer.Revenge_Dead_Teammates / 100)
