#!mainFile "../../../main.opy"

# 工坊没有伤前固定点数减伤动作(startDamageModification 只接受百分比), 只能用受伤后回补实现。
# 已知缺口: 一击致死的伤害无法回补(playerTookDamage 触发时玩家已死亡, setHealth 不生效), 本方案不防秒杀。
#!define UPGRADE_ROW_CRUSADER ["十字军铠甲", "受到伤害时抵消 15～80 点伤害（随波次成长）", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Crusader armor":
    @Event playerTookDamage
    @Team 2
    @Condition Is_Attack_Phase
    @Condition Tech_Id.CRUSADER in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.isAlive()
    @Condition eventDamage > 0
    @Condition attacker != null
    @Condition attacker != eventPlayer

    eventPlayer.setHealth(min(
        eventPlayer.getHealth() + min(round(15 + 65 * min(max((Current_Wave - 1) / max((Total_Wave_Count - 1) / 2, 1), 0), 1)), eventDamage),
        eventPlayer.getMaxHealth()
    ))
    playEffect(eventPlayer, DynamicEffect.BRIGITTE_REPAIR_PACK_ARMOR, Color.YELLOW, eventPlayer.getPosition(), 0.5)
    wait()
