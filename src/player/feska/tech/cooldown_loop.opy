#!mainFile "../../../main.opy"

# 无限循环往复: 基础 20%, 每完成一波进攻再 +5%, 上限 80%。按进攻波次成长, 12 波设置下第 12 波满值。
#!define feskaCooldownGrowthPercent() min(20 + 5 * Current_Wave, 80)

# 两个科技互斥(同时持有会重复压缩同一次冷却), 共用同一套规则与状态, 因此放在同一个文件。
#!define feskaCooldownKeep(p) (0.5 if Tech_Id.COOLDOWN_LOOP in p.Owned_Tech_Ids else (100 - feskaCooldownGrowthPercent()) / 100)

# 状态表下标, 与 Cooldown_Last_Seen / Cooldown_Applied 的长度对齐。
#!define FESKA_SLOT_ABILITY_1 0
#!define FESKA_SLOT_ABILITY_2 1
#!define FESKA_SLOT_SECONDARY 2
#!define FESKA_SLOT_RELOAD 3
#!define FESKA_SLOT_JUMP 4

#!define UPGRADE_ROW_COOLDOWN_LOOP ["循环往复", "获得 50% 冷却缩减", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]
#!define UPGRADE_ROW_COOLDOWN_LOOP_GROWTH ["无限循环往复", "获得 20% 冷却缩减，每完成一个波次额外获得 5%", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

def feskaCompressCooldown():
    @Name "Feska - compress cooldown"

    # 工坊没有"冷却时间修正"属性, 只能在冷却启动后改写剩余时间。
    # 读数 > 0 说明该按键有冷却在计时(也就说明可读取); 读数 <= 0 时无从判断, 也不调用设置。
    # 归零(本次冷却结束)或读数变大(新一次施放/冷却被重新计时)才复位"本次已压", 同一次冷却只压一次。
    Target_Player.Cooldown_Probe = Target_Player.getAbilityCooldown(Cooldown_Button)
    if Target_Player.Cooldown_Probe <= 0 or Target_Player.Cooldown_Probe > Target_Player.Cooldown_Last_Seen[Cooldown_Slot]:
        Target_Player.Cooldown_Applied[Cooldown_Slot] = false
    # 技能 1/技能 2 施放中不改写冷却(可能打断引导), 该状态由调用方给出。
    if Target_Player.Cooldown_Probe > 0 and not Target_Player.Cooldown_Applied[Cooldown_Slot] and not Cooldown_In_Use:
        Target_Player.Cooldown_Probe = Target_Player.Cooldown_Probe * feskaCooldownKeep(Target_Player)
        Target_Player.setAbilityCooldown(Cooldown_Button, Target_Player.Cooldown_Probe)
        Target_Player.Cooldown_Applied[Cooldown_Slot] = true
    Target_Player.Cooldown_Last_Seen[Cooldown_Slot] = Target_Player.Cooldown_Probe


rule "Feska - Cooldown loop ability":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.COOLDOWN_LOOP in eventPlayer.Owned_Tech_Ids or Tech_Id.COOLDOWN_LOOP_GROWTH in eventPlayer.Owned_Tech_Ids

    # 技能 1/技能 2 有"正在使用"状态: 等施放结束再压。
    wait(0.2, Wait.ABORT_WHEN_FALSE)
    Target_Player = eventPlayer
    Cooldown_Slot = FESKA_SLOT_ABILITY_1
    Cooldown_Button = Button.ABILITY_1
    Cooldown_In_Use = eventPlayer.isUsingAbility1()
    feskaCompressCooldown()
    Cooldown_Slot = FESKA_SLOT_ABILITY_2
    Cooldown_Button = Button.ABILITY_2
    Cooldown_In_Use = eventPlayer.isUsingAbility2()
    feskaCompressCooldown()
    if ruleCondition:
        loop()


rule "Feska - Cooldown loop button":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.COOLDOWN_LOOP in eventPlayer.Owned_Tech_Ids or Tech_Id.COOLDOWN_LOOP_GROWTH in eventPlayer.Owned_Tech_Ids

    # 副武器/换弹/跳跃没有"正在使用"状态, 只能看冷却读数: 读到冷却就直接压, 读到 0 表示没有可压的冷却。
    # 设置不生效的按键下一轮读到的仍是大值, 只按复位处理再试一次, 不会把冷却压坏。
    wait(0.2, Wait.ABORT_WHEN_FALSE)
    Target_Player = eventPlayer
    Cooldown_In_Use = false
    Cooldown_Slot = FESKA_SLOT_SECONDARY
    Cooldown_Button = Button.SECONDARY_FIRE
    feskaCompressCooldown()
    Cooldown_Slot = FESKA_SLOT_RELOAD
    Cooldown_Button = Button.RELOAD
    feskaCompressCooldown()
    Cooldown_Slot = FESKA_SLOT_JUMP
    Cooldown_Button = Button.JUMP
    feskaCompressCooldown()
    if ruleCondition:
        loop()
