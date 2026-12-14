#!mainFile "../../../main.opy"

#!define FESKA_COOLDOWN_BUTTONS [Button.ABILITY_1, Button.ABILITY_2, Button.SECONDARY_FIRE, Button.RELOAD, Button.JUMP]

# 无限循环往复: 基础 20%, 每完成一波进攻再 +5%, 上限 80%。按进攻波次成长, 12 波设置下第 12 波满值。
#!define feskaCooldownGrowthPercent() min(20 + 5 * Current_Wave, 80)

# 两个科技互斥(同时持有会重复压缩同一次冷却), 共用一条扫描规则与一份状态, 因此放在同一个文件。
#!define feskaCooldownKeep(p) (0.5 if Tech_Id.COOLDOWN_LOOP in p.Owned_Tech_Ids else (100 - feskaCooldownGrowthPercent()) / 100)

# 只有技能 1/技能 2 有"正在使用"状态; 副武器、换弹、跳跃没有, 直接视为已结束。
#!define feskaAbilityInUse(p, b) ((b == Button.ABILITY_1 and p.isUsingAbility1()) or (b == Button.ABILITY_2 and p.isUsingAbility2()))

#!define UPGRADE_ROW_COOLDOWN_LOOP ["循环往复", "获得 50% 冷却缩减", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]
#!define UPGRADE_ROW_COOLDOWN_LOOP_GROWTH ["无限循环往复", "获得 20% 冷却缩减，每完成一个波次额外获得 5%", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Cooldown loop":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.COOLDOWN_LOOP in eventPlayer.Owned_Tech_Ids or Tech_Id.COOLDOWN_LOOP_GROWTH in eventPlayer.Owned_Tech_Ids

    # 工坊没有"冷却时间修正"属性, 只能在冷却启动后按比例改写剩余时间。
    # 每个按键每次冷却只压一次: 施放结束(不再使用中)时压, 压完标记已处理, 冷却归零或读数变大(新一次施放)才复位。
    wait(0.2, Wait.ABORT_WHEN_FALSE)
    for Loop_Index in range(5):
        eventPlayer.Cooldown_Button = FESKA_COOLDOWN_BUTTONS[Loop_Index]
        eventPlayer.Cooldown_Probe = eventPlayer.getAbilityCooldown(eventPlayer.Cooldown_Button)
        if eventPlayer.Cooldown_Probe <= 0 or eventPlayer.Cooldown_Probe > eventPlayer.Cooldown_Last_Seen[Loop_Index]:
            eventPlayer.Cooldown_Applied[Loop_Index] = false
        if eventPlayer.Cooldown_Probe > 0 and not eventPlayer.Cooldown_Applied[Loop_Index] and not feskaAbilityInUse(eventPlayer, eventPlayer.Cooldown_Button):
            eventPlayer.Cooldown_Probe = eventPlayer.Cooldown_Probe * feskaCooldownKeep(eventPlayer)
            eventPlayer.setAbilityCooldown(eventPlayer.Cooldown_Button, eventPlayer.Cooldown_Probe)
            eventPlayer.Cooldown_Applied[Loop_Index] = true
        eventPlayer.Cooldown_Last_Seen[Loop_Index] = eventPlayer.Cooldown_Probe
    if ruleCondition:
        loop()
