#!mainFile "../../../main.opy"

#!define FESKA_CONDUIT_DURATION 3
#!define FESKA_CONDUIT_BASE_DAMAGE 22
#!define FESKA_CONDUIT_MAX_HEALTH_PERCENT 2
#!define FESKA_CONDUIT_COOLDOWN_REDUCTION 0.25
#!define FESKA_CONDUIT_STACK_ICD 0.5

# Conduit_Data 四列子数组下标: [目标列表, 层数列表, 到期时间列表, 下次可叠层时间列表]
#!define CONDUIT_COL_TARGETS 0
#!define CONDUIT_COL_STACKS 1
#!define CONDUIT_COL_EXPIRES 2
#!define CONDUIT_COL_NEXT_STACK 3

globalvar Conduit_Index
globalvar Conduit_Tick_Index
globalvar Conduit_Col
globalvar Conduit_Total_Stacks
globalvar Conduit_Reduction

#!define UPGRADE_ROW_INFERNAL_CONDUIT ["炼狱熔硫", "技能施加无限叠加的灼烧，持续{0}秒，每秒造成层数×{1} + 目标最大生命值{2}%的伤害，并缩短技能冷却时间".format(FESKA_CONDUIT_DURATION, FESKA_CONDUIT_BASE_DAMAGE, FESKA_CONDUIT_MAX_HEALTH_PERCENT), UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

# 每个玩家只对自己造成的灼烧计层与结算减 CD；ICD 外的命中叠 1 层并整组刷新到期时间。
rule "Feska - Infernal conduit apply":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.INFERNAL_CONDUIT in eventPlayer.Owned_Tech_Ids
    @Condition eventAbility in [Button.ABILITY_1, Button.ABILITY_2, Button.SECONDARY_FIRE]
    @Condition eventDamage > 0
    @Condition not eventPlayer.Is_Spawning_Derived_Damage

    Conduit_Index = eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS].index(victim)
    if Conduit_Index >= 0 and eventPlayer.Conduit_Data[CONDUIT_COL_NEXT_STACK][Conduit_Index] > getTotalTimeElapsed():
        return
    if Conduit_Index >= 0:
        eventPlayer.Conduit_Data[CONDUIT_COL_STACKS][Conduit_Index] += 1
        eventPlayer.Conduit_Data[CONDUIT_COL_EXPIRES][Conduit_Index] = getTotalTimeElapsed() + FESKA_CONDUIT_DURATION
        eventPlayer.Conduit_Data[CONDUIT_COL_NEXT_STACK][Conduit_Index] = getTotalTimeElapsed() + FESKA_CONDUIT_STACK_ICD
    else:
        eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS].append(victim)
        eventPlayer.Conduit_Data[CONDUIT_COL_STACKS].append(1)
        eventPlayer.Conduit_Data[CONDUIT_COL_EXPIRES].append(getTotalTimeElapsed() + FESKA_CONDUIT_DURATION)
        eventPlayer.Conduit_Data[CONDUIT_COL_NEXT_STACK].append(getTotalTimeElapsed() + FESKA_CONDUIT_STACK_ICD)
    victim.setStatusEffect(eventPlayer, Status.BURNING, FESKA_CONDUIT_DURATION)


# 灼烧伤害走 damage()，eventAbility 为空不会重新叠层；减 CD 先汇总层数再对每个基础技能槽写一次。
rule "Feska - Infernal conduit tick":
    @Event eachPlayer
    @Team 2
    @Condition not eventPlayer.isDummy()
    @Condition len(eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS]) > 0 or Tech_Id.INFERNAL_CONDUIT in eventPlayer.Owned_Tech_Ids

    wait(1, Wait.ABORT_WHEN_FALSE)
    Conduit_Tick_Index = len(eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS]) - 1
    while Conduit_Tick_Index >= 0:
        if not eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS][Conduit_Tick_Index].isAlive() or eventPlayer.Conduit_Data[CONDUIT_COL_EXPIRES][Conduit_Tick_Index] <= getTotalTimeElapsed():
            for Conduit_Col in range(4):
                eventPlayer.Conduit_Data[Conduit_Col] = eventPlayer.Conduit_Data[Conduit_Col].slice(0, Conduit_Tick_Index).concat(eventPlayer.Conduit_Data[Conduit_Col].slice(Conduit_Tick_Index + 1, len(eventPlayer.Conduit_Data[Conduit_Col])))
        Conduit_Tick_Index -= 1
    if Is_Attack_Phase and eventPlayer.isAlive() and len(eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS]) > 0 and Tech_Id.INFERNAL_CONDUIT in eventPlayer.Owned_Tech_Ids:
        Conduit_Total_Stacks = 0
        eventPlayer.Is_Spawning_Derived_Damage = true
        for Conduit_Tick_Index in range(len(eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS])):
            Conduit_Total_Stacks += eventPlayer.Conduit_Data[CONDUIT_COL_STACKS][Conduit_Tick_Index]
            damage(eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS][Conduit_Tick_Index], eventPlayer, eventPlayer.Conduit_Data[CONDUIT_COL_STACKS][Conduit_Tick_Index] * FESKA_CONDUIT_BASE_DAMAGE + ceil(eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS][Conduit_Tick_Index].getMaxHealth() * FESKA_CONDUIT_MAX_HEALTH_PERCENT / 100))
        Conduit_Reduction = Conduit_Total_Stacks * FESKA_CONDUIT_COOLDOWN_REDUCTION
        if eventPlayer.getAbilityCooldown(Button.ABILITY_1) > 0:
            eventPlayer.setAbilityCooldown(Button.ABILITY_1, max(0, eventPlayer.getAbilityCooldown(Button.ABILITY_1) - Conduit_Reduction))
        if eventPlayer.getAbilityCooldown(Button.ABILITY_2) > 0:
            eventPlayer.setAbilityCooldown(Button.ABILITY_2, max(0, eventPlayer.getAbilityCooldown(Button.ABILITY_2) - Conduit_Reduction))
        if eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) > 0:
            eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, max(0, eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) - Conduit_Reduction))
        wait(0.032)
        eventPlayer.Is_Spawning_Derived_Damage = false
    if ruleCondition:
        loop()
