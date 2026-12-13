#!mainFile "../../../main.opy"

# 派生伤害与狂战士禁疗期间不触发: 前者会自我递归, 后者本来就无法被治疗。
#!define UPGRADE_ROW_UNYIELDING ["屹立不倒", "全能吸血：任意伤害来源回复伤害量 × 已损失生命百分比", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, abilityIconString(Hero.REAPER, Button.ABILITY_1), []]

rule "Feska - Unyielding":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.UNYIELDING in eventPlayer.Owned_Tech_Ids
    @Condition eventDamage > 0
    @Condition eventPlayer.isAlive()
    @Condition not eventPlayer.Is_Berserk
    @Condition not eventPlayer.Is_Spawning_Derived_Damage

    heal(eventPlayer, null, eventDamage * feskaMissingHealthPercent(eventPlayer) / 100)
