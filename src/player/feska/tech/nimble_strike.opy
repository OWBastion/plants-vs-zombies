#!mainFile "../../../main.opy"

#!define FESKA_NIMBLE_STRIKE_REDUCTION 0.5
#!define UPGRADE_ROW_NIMBLE_STRIKE ["灵巧一击", "造成暴击时，所有技能冷却时间减少 0.5 秒", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Nimble strike":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.NIMBLE_STRIKE in eventPlayer.Owned_Tech_Ids
    @Condition eventWasCriticalHit

    Cooldown_Reduce_Buttons = FESKA_ALL_COOLDOWN_BUTTONS
    Cooldown_Reduce_Amount = FESKA_NIMBLE_STRIKE_REDUCTION
    feskaReduceCooldowns()
