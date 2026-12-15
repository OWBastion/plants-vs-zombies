#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_SELF_REPAIR ["自我修复", "每秒恢复 8% 最大生命值", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Regeneration":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isAlive()
    # 狂战士禁疗: 自我修复在狂战士期间不回血。
    @Condition not eventPlayer.Is_Berserk
    @Condition Tech_Id.SELF_REPAIR in eventPlayer.Owned_Tech_Ids

    wait(1, Wait.ABORT_WHEN_FALSE)
    # 受伤时才播受治疗效果, 满血不闪。治疗者记本人名下, 急救用具与治疗强度才生效。
    if eventPlayer.getHealth() < eventPlayer.getMaxHealth():
        playEffect(eventPlayer, DynamicEffect.BRIGITTE_WHIP_SHOT_HEAL_AREA, Color.GREEN, eventPlayer, 1)
    heal(eventPlayer, eventPlayer, eventPlayer.getMaxHealth() * 0.08)
    if ruleCondition:
        loop()
