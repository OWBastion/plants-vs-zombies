#!mainFile "../../../main.opy"

#!define FESKA_EXECUTE_THRESHOLD 12
#!define UPGRADE_ROW_EXECUTE ["铁血无情", "处决生命值低于 12% 的敌人", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Execute":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.EXECUTE in eventPlayer.Owned_Tech_Ids
    @Condition victim.isAlive()
    @Condition victim.getHealth() <= victim.getMaxHealth() * FESKA_EXECUTE_THRESHOLD / 100

    playEffect(getPlayers(Team.2), DynamicEffect.SIGMA_HYPERSPHERE_IMPLOSION, Color.PURPLE, victim, 1)
    damage(victim, eventPlayer, victim.getHealth() + victim.getMaxHealth() * 2)
