#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_ULTIMATE_CHARGE ["我按Q辣", "每秒获得 3.34% 终极技能充能", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, abilityIconString(Hero.ROADHOG, Button.ULTIMATE), []]

rule "Feska - Ultimate charge":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.ULTIMATE_CHARGE in eventPlayer.Owned_Tech_Ids

    wait(1, Wait.ABORT_WHEN_FALSE)
    eventPlayer.setUltCharge(min(eventPlayer.getUltCharge() + 3.34, 100))
    if ruleCondition:
        loop()
