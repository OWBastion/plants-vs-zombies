#!mainFile "../../../main.opy"

# getPlayersInRadius 会带上死亡玩家, 这里按存活过滤。
#!define FESKA_DEATH_RATTLE_RADIUS 25
#!define FESKA_DEATH_RATTLE_SHARE 1.5
#!define UPGRADE_ROW_DEATH_RATTLE ["亡语", "阵亡后爆炸，对 25 米范围内的敌人造成你 150% 最大生命值的伤害，并复活", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Death rattle":
    @Event playerDied
    @Team 2
    @Condition Tech_Id.DEATH_RATTLE in eventPlayer.Owned_Tech_Ids

    damage(getPlayersInRadius(eventPlayer.getPosition(), FESKA_DEATH_RATTLE_RADIUS, Team.1, LosCheck.SURFACES).filter(lambda player: player.isAlive()), eventPlayer, eventPlayer.getMaxHealth() * FESKA_DEATH_RATTLE_SHARE)
    playEffect(getAllPlayers(), DynamicEffect.DVA_SELF_DESTRUCT_EXPLOSION, Color.RED, eventPlayer.getPosition(), 100)
    playEffect(getAllPlayers(), DynamicEffect.DVA_SELF_DESTRUCT_EXPLOSION_SOUND, null, eventPlayer.getPosition(), 100)
    wait(2, Wait.IGNORE_CONDITION)
    eventPlayer.respawn()
