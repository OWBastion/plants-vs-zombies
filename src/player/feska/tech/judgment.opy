#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_JUDGMENT ["裁决使", "造成最后一击时，刷新所有技能冷却；对生命值低于 30% 的敌人造成的伤害提高 20%", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Judgment":
    @Event playerDealtFinalBlow
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.JUDGMENT in eventPlayer.Owned_Tech_Ids

    eventPlayer.setAbilityCooldown(Button.ABILITY_1, 0)
    eventPlayer.setAbilityCooldown(Button.ABILITY_2, 0)
    eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)
    eventPlayer.setAbilityCooldown(Button.RELOAD, 0)
    eventPlayer.setAbilityCooldown(Button.JUMP, 0)


rule "Feska - Judgment low health bonus":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.JUDGMENT in eventPlayer.Owned_Tech_Ids

    # 接收者按当前生命比例每帧重算, 敌人跨过 30% 阈值自动增删; 与统一增伤修改器相乘。
    startDamageModification(getPlayers(Team.1).filter(lambda player: player.getHealth() < player.getMaxHealth() * 0.3), eventPlayer, 120, DamageReeval.RECEIVERS_AND_DAMAGERS)
    eventPlayer.Judgment_Modification_Id = getLastDamageModification()
