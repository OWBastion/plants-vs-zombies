#!mainFile "../../../main.opy"

#!define feskaCooldownGrowthPercent() min(20 + 5 * Current_Wave, 80)

#!define feskaCooldownKeep(p) (0.5 if Tech_Id.COOLDOWN_LOOP in p.Owned_Tech_Ids else (100 - feskaCooldownGrowthPercent()) / 100)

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
    Target_Player.Cooldown_Probe = Target_Player.getAbilityCooldown(Cooldown_Button)
    if Target_Player.Cooldown_Probe <= 0 or Target_Player.Cooldown_Probe > Target_Player.Cooldown_Last_Seen[Cooldown_Slot]:
        Target_Player.Cooldown_Applied[Cooldown_Slot] = false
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
