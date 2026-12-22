#!mainFile "../../../main.opy"

# 伤害调整的接收者按"最大生命值高于自身"过滤并持续重算, 敌人跨过自身生命上限时自动增删;
# 与统一增伤修改器按乘法叠乘。getMaxHealth 含僵尸波次缩放与本模式生命池。
#!define FESKA_GIANT_SLAYER_PERCENT 125
#!define UPGRADE_ROW_GIANT_SLAYER ["巨人杀手", "对最大生命值高于你的敌人造成的伤害提高 25%", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Giant slayer":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.GIANT_SLAYER in eventPlayer.Owned_Tech_Ids

    startDamageModification(getPlayers(Team.1).filter(lambda player: player.getMaxHealth() > eventPlayer.getMaxHealth()), eventPlayer, FESKA_GIANT_SLAYER_PERCENT, DamageReeval.RECEIVERS_AND_DAMAGERS)
    eventPlayer.Giant_Slayer_Modification_Id = getLastDamageModification()
