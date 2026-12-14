#!mainFile "../../../main.opy"

# 范围限制用伤害调整的接收者过滤实现: 只把 15 米外僵尸的受伤百分比压到 0, 数组随重算刷新,
# 僵尸进出 15 米自动生效或失效。与既有伤害加成相乘仍是 0。
# 两列加成由 feskaRecountTechStats 结算; 范围修改器由 feskaApplyTechSideEffects 建立,
# 这样潘多拉重掷后仍持有本科技时也能重新挂上。
#!define UPGRADE_ROW_DRAW_SWORD ["亮出你的剑", "仅能在 15 米内造成伤害，伤害提高 75%，最大生命值提高 50%\n获得 75% 生命汲取", UPGRADE_KIND_TECH, 0, 1, 75, 50, 0, []]

rule "Feska - Draw sword lifesteal":
    @Event playerDealtDamage
    @Team 2
    @Condition Tech_Id.DRAW_SWORD in eventPlayer.Owned_Tech_Ids
    @Condition victim.getTeam() == Team.1
    # 只算武器/近战命中, 与冰寒之刃同口径。
    @Condition eventAbility in [Button.PRIMARY_FIRE, Button.SECONDARY_FIRE, Button.MELEE]
    # 范围外伤害已压到 0, 不会产生吸血; 狂战士禁疗。
    @Condition not eventPlayer.Is_Berserk

    heal(eventPlayer, null, eventDamage * 0.75)
