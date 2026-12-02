#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_ULTIMATE_LOOP ["终极循环往复", "终极技能消灭敌人时，返还 25% 终极技能充能", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, abilityIconString(Hero.REINHARDT, Button.ULTIMATE), []]

rule "Feska - Ultimate loop":
    @Event playerDealtFinalBlow
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.ULTIMATE_LOOP in eventPlayer.Owned_Tech_Ids
    @Condition eventAbility == Button.ULTIMATE

    if eventPlayer.getUltCharge() < 100:
        playEffect(eventPlayer, DynamicEffect.SYMMETRA_TELEPORTER_REAPPEAR_SOUND, null, eventPlayer, 10)
    eventPlayer.setUltCharge(min(eventPlayer.getUltCharge() + 25, 100))
