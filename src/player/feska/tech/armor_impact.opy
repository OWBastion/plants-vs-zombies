#!mainFile "../../../main.opy"

# 工坊没有"使用技能"事件, 用"正在使用技能"状态与技能冷却读数捕捉施放:
# 最大护甲值取 Max Health of Type(ARMOR), 含英雄基础护甲、反应装甲与属性强化护甲。
# damage() 派生的伤害事件 eventAbility 为空, 不满足主武器/近战条件, 不会自我递归。
#!define FESKA_ARMOR_IMPACT_BASE 75
#!define FESKA_ARMOR_IMPACT_ARMOR_MULTIPLIER 2
#!define UPGRADE_ROW_ARMOR_IMPACT ["装甲冲击", "使用技能后，下一次主武器或近战攻击造成 75 + 200% 最大护甲值的额外伤害", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Armor impact arm ability 1":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.ARMOR_IMPACT in eventPlayer.Owned_Tech_Ids
    @Condition (eventPlayer.isUsingAbility1() or eventPlayer.getAbilityCooldown(Button.ABILITY_1) > 0)

    eventPlayer.Is_Armor_Impact_Armed = true


rule "Feska - Armor impact arm ability 2":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.ARMOR_IMPACT in eventPlayer.Owned_Tech_Ids
    @Condition (eventPlayer.isUsingAbility2() or eventPlayer.getAbilityCooldown(Button.ABILITY_2) > 0)

    eventPlayer.Is_Armor_Impact_Armed = true


rule "Feska - Armor impact arm ultimate":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.ARMOR_IMPACT in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.isUsingUltimate()

    eventPlayer.Is_Armor_Impact_Armed = true


rule "Feska - Armor impact strike":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.ARMOR_IMPACT in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.Is_Armor_Impact_Armed
    @Condition (eventAbility == Button.PRIMARY_FIRE or feskaOnePunchIsMelee(eventPlayer.getHero(), eventAbility))
    @Condition eventDamage > 0

    eventPlayer.Is_Armor_Impact_Armed = false
    playEffect(eventPlayer, DynamicEffect.DOOMFIST_RISING_UPPERCUT_IMPACT, Color.ORANGE, victim, 0.5)
    damage(victim, eventPlayer, FESKA_ARMOR_IMPACT_BASE + eventPlayer.getMaxHealthOfType(Health.ARMOR) * FESKA_ARMOR_IMPACT_ARMOR_MULTIPLIER)
