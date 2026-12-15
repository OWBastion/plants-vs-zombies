#!mainFile "../../../main.opy"

# 复仇: 每失去一名队友, +25% 增伤与 25% 全能吸血。
# 阵亡人数 = 队伍人数 - 存活人数, 两处都现算不存状态。
# 增伤写在 feskaDamagePercent 里, 统一伤害修改器带 DMGPERCENT 重算, 人数变化自动生效。
# 吸血在造成伤害事件里结算。
#!define UPGRADE_ROW_REVENGE ["复仇", "每失去一名队友：造成的伤害提高 25%，并获得 25% 全能吸血", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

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
    heal(eventPlayer, eventPlayer, eventDamage * 25 * (getNumberOfPlayers(Team.2) - getNumberOfLivingPlayers(Team.2)) / 100)
