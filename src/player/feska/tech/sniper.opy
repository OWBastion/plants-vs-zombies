#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_SNIPER ["老练狙神", "对 15 米外的敌人造成伤害时，返还所用技能 70% 的剩余冷却时间", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

playervar Sniper_Next_At

rule "Feska - Sniper":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.SNIPER in eventPlayer.Owned_Tech_Ids
    @Condition getTotalTimeElapsed() >= eventPlayer.Sniper_Next_At
    @Condition eventAbility in [Button.ABILITY_1, Button.ABILITY_2, Button.SECONDARY_FIRE]
    @Condition distance(eventPlayer, victim) >= 15

    if eventPlayer.getAbilityCooldown(eventAbility) > 0:
        eventPlayer.Sniper_Next_At = getTotalTimeElapsed() + 1
        eventPlayer.setAbilityCooldown(eventAbility, eventPlayer.getAbilityCooldown(eventAbility) * 0.3)
        playEffect(eventPlayer, DynamicEffect.SOMBRA_TRANSLOCATOR_REAPPEAR_SOUND, null, eventPlayer, 10)
