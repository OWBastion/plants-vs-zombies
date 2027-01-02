#!mainFile "../../../main.opy"

# 工坊无法延后伤害结算, 只能先回补再扣回: heal 之后立刻起一段 2 秒的持续伤害。
#!define FESKA_DEATH_DANCE_SHARE 0.5
#!define FESKA_DEATH_DANCE_SECONDS 2
#!define UPGRADE_ROW_DEATH_DANCE ["死亡之舞", "受到的50%伤害在 2 秒内以流血形式扣除\n参与消灭回复 40～100 + 10% 最大生命值", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Death dance":
    @Event playerTookDamage
    @Team 2
    @Condition Is_Attack_Phase
    @Condition Tech_Id.DEATH_DANCE in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.isAlive()
    @Condition eventDamage > 0
    @Condition attacker != null
    @Condition attacker.getTeam() == Team.1
    @Condition not eventPlayer.Is_Berserk

    Bleed_Amount = min(eventDamage * FESKA_DEATH_DANCE_SHARE, eventPlayer.getMaxHealth() - eventPlayer.getHealth())
    if Bleed_Amount > 0:
        heal(eventPlayer, null, Bleed_Amount)
        eventPlayer.startDamageOverTime(null, FESKA_DEATH_DANCE_SECONDS, Bleed_Amount / FESKA_DEATH_DANCE_SECONDS)


rule "Feska - Death dance elimination heal":
    @Event playerEarnedElimination
    @Team 2
    @Condition Is_Attack_Phase
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.DEATH_DANCE in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.isAlive()
    @Condition not eventPlayer.Is_Berserk

    heal(
        eventPlayer,
        eventPlayer,
        round(40 + 60 * min(max((Current_Wave - 1) / max((Total_Wave_Count - 1) / 2, 1), 0), 1)) + eventPlayer.getMaxHealth() * 0.10
    )
