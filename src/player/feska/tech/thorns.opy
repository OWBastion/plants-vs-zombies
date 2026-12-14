#!mainFile "../../../main.opy"

# 生命列由 feskaRecountTechStats 结算, 本文件只保留反弹伤害的规则。
#!define UPGRADE_ROW_THORNS ["反甲", "最大生命值提高 20%，受到攻击时向攻击者反弹 50% 所受伤害", UPGRADE_KIND_TECH, 0, 1, 0, 20, 0, []]

rule "Feska - Thorns":
    @Event playerTookDamage
    @Team 2
    @Condition Is_Attack_Phase
    # 显式判空: 脚本流血与自损的 attacker 为 null, 不在 null 上调用成员方法。
    @Condition attacker != null
    @Condition attacker.getTeam() == Team.1
    @Condition Tech_Id.THORNS in eventPlayer.Owned_Tech_Ids
    @Condition not eventPlayer.Is_Spawning_Derived_Damage

    playEffect(eventPlayer, DynamicEffect.REINHARDT_FIRE_STRIKE_TARGET_IMPACT, Color.ORANGE, attacker, 0.5)
    damage(attacker, eventPlayer, eventDamage * 0.5)
