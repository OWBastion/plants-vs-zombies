#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_UNYIELDING ["屹立不倒", "每损失 1% 生命值，获得 2% 全能吸血", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Unyielding":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.UNYIELDING in eventPlayer.Owned_Tech_Ids
    @Condition eventDamage > 0
    @Condition eventPlayer.isAlive()
    @Condition not eventPlayer.Is_Berserk
    @Condition not eventPlayer.Is_Spawning_Derived_Damage

    heal(
        eventPlayer,
        eventPlayer,
        eventDamage * min(max(100 - 100 * eventPlayer.getHealth() / max(
            eventPlayer.Base_Max_Health * (100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100
            + eventPlayer.Heartsteel_Flat_Health
            + 25 * eventPlayer.Bonus_By_Stat[Stat_Bonus.ARMOR],
            1
        ), 0), 100) / 100 * 2
    )
