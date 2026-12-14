#!mainFile "../../../main.opy"

#!define FESKA_COOLDOWN_BUTTONS [Button.ABILITY_1, Button.ABILITY_2, Button.SECONDARY_FIRE]

# 无限循环往复: 基础 20%, 每完成一波进攻再 +5%, 上限 80%。按进攻波次成长, 12 波设置下第 12 波满值。
#!define feskaCooldownGrowthPercent() min(20 + 5 * Current_Wave, 80)

# 两个科技互斥(同时持有会重复压缩同一次冷却), 共用一条扫描规则与一份状态, 因此放在同一个文件。
#!define feskaCooldownKeep(p) (0.5 if Tech_Id.COOLDOWN_LOOP in p.Owned_Tech_Ids else (100 - feskaCooldownGrowthPercent()) / 100)

#!define UPGRADE_ROW_COOLDOWN_LOOP ["循环往复", "技能 1、技能 2 与副武器的冷却减少 50%", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, abilityIconString(Hero.TRACER, Button.ABILITY_2), []]
#!define UPGRADE_ROW_COOLDOWN_LOOP_GROWTH ["无限循环往复", "技能 1、技能 2 与副武器的冷却减少 20%，每完成一波进攻额外减少 5%，最多 80%", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, abilityIconString(Hero.TRACER, Button.ABILITY_1), []]

rule "Feska - Cooldown loop":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.COOLDOWN_LOOP in eventPlayer.Owned_Tech_Ids or Tech_Id.COOLDOWN_LOOP_GROWTH in eventPlayer.Owned_Tech_Ids

    # 工坊没有"冷却时间修正"属性, 只能在冷却启动后按比例改写剩余时间。
    # 扫描到读数比上次高说明刚施放, 这时压一次; 压完写入的读数即新的剩余时间, 下一次扫描只会更小, 不会重复压。
    wait(0.2, Wait.ABORT_WHEN_FALSE)
    for Loop_Index in range(3):
        eventPlayer.Cooldown_Button = FESKA_COOLDOWN_BUTTONS[Loop_Index]
        eventPlayer.Cooldown_Probe = eventPlayer.getAbilityCooldown(eventPlayer.Cooldown_Button)
        if eventPlayer.Cooldown_Probe > eventPlayer.Cooldown_Last_Seen[Loop_Index]:
            eventPlayer.Cooldown_Last_Seen[Loop_Index] = eventPlayer.Cooldown_Probe * feskaCooldownKeep(eventPlayer)
            eventPlayer.setAbilityCooldown(eventPlayer.Cooldown_Button, eventPlayer.Cooldown_Last_Seen[Loop_Index])
        else:
            eventPlayer.Cooldown_Last_Seen[Loop_Index] = eventPlayer.Cooldown_Probe
    if ruleCondition:
        loop()
