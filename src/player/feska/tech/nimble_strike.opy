#!mainFile "../../../main.opy"

#!define FESKA_NIMBLE_STRIKE_REDUCTION 0.5
#!define UPGRADE_ROW_NIMBLE_STRIKE ["灵巧一击", "造成暴击时，所有技能冷却时间减少 0.5 秒", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Nimble strike":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.NIMBLE_STRIKE in eventPlayer.Owned_Tech_Ids
    @Condition eventWasCriticalHit

    if eventPlayer.getAbilityCooldown(Button.ABILITY_1) > 0:
        eventPlayer.setAbilityCooldown(Button.ABILITY_1, max(0, eventPlayer.getAbilityCooldown(Button.ABILITY_1) - FESKA_NIMBLE_STRIKE_REDUCTION))
    if eventPlayer.getAbilityCooldown(Button.ABILITY_2) > 0:
        eventPlayer.setAbilityCooldown(Button.ABILITY_2, max(0, eventPlayer.getAbilityCooldown(Button.ABILITY_2) - FESKA_NIMBLE_STRIKE_REDUCTION))
    if eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) > 0:
        eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, max(0, eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) - FESKA_NIMBLE_STRIKE_REDUCTION))
    if eventPlayer.getAbilityCooldown(Button.RELOAD) > 0:
        eventPlayer.setAbilityCooldown(Button.RELOAD, max(0, eventPlayer.getAbilityCooldown(Button.RELOAD) - FESKA_NIMBLE_STRIKE_REDUCTION))
    if eventPlayer.getAbilityCooldown(Button.JUMP) > 0:
        eventPlayer.setAbilityCooldown(Button.JUMP, max(0, eventPlayer.getAbilityCooldown(Button.JUMP) - FESKA_NIMBLE_STRIKE_REDUCTION))
