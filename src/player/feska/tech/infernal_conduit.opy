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
globalvar Conduit_Tick_Target
globalvar Conduit_Tick_Stacks

#!define UPGRADE_ROW_INFERNAL_CONDUIT ["炼狱熔硫", "技能施加一层无限叠加的灼烧，在3秒内每秒造成10 + 2%最大生命值伤害，并缩短技能冷却时间", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

# 每个玩家只对自己造成的灼烧计层与结算减 CD；ICD 外的命中叠 1 层并整组刷新到期时间。
rule "Feska - Infernal conduit apply":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.INFERNAL_CONDUIT in eventPlayer.Owned_Tech_Ids
    @Condition eventAbility in [Button.ABILITY_1, Button.ABILITY_2, Button.SECONDARY_FIRE, Button.ULTIMATE]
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
    # 单趟过滤掉死亡或已过期的目标并重建四列, 避免每删一个目标就切片重建全部四列。
    Conduit_Keep_Targets = []
    Conduit_Keep_Stacks = []
    Conduit_Keep_Expires = []
    Conduit_Keep_Next = []
    for Conduit_Tick_Index in range(len(eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS])):
        Conduit_Tick_Target = eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS][Conduit_Tick_Index]
        Conduit_Tick_Stacks = eventPlayer.Conduit_Data[CONDUIT_COL_STACKS][Conduit_Tick_Index]
        Conduit_Tick_Expires = eventPlayer.Conduit_Data[CONDUIT_COL_EXPIRES][Conduit_Tick_Index]
        if Conduit_Tick_Target.isAlive() and Conduit_Tick_Expires > getTotalTimeElapsed():
            Conduit_Keep_Targets.append(Conduit_Tick_Target)
            Conduit_Keep_Stacks.append(Conduit_Tick_Stacks)
            Conduit_Keep_Expires.append(Conduit_Tick_Expires)
            Conduit_Keep_Next.append(eventPlayer.Conduit_Data[CONDUIT_COL_NEXT_STACK][Conduit_Tick_Index])
    eventPlayer.Conduit_Data = [Conduit_Keep_Targets, Conduit_Keep_Stacks, Conduit_Keep_Expires, Conduit_Keep_Next]
    if Is_Attack_Phase and eventPlayer.isAlive() and len(eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS]) > 0 and Tech_Id.INFERNAL_CONDUIT in eventPlayer.Owned_Tech_Ids:
        Conduit_Total_Stacks = 0
        eventPlayer.Is_Spawning_Derived_Damage = true
        for Conduit_Tick_Index in range(len(eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS])):
            Conduit_Tick_Target = eventPlayer.Conduit_Data[CONDUIT_COL_TARGETS][Conduit_Tick_Index]
            Conduit_Tick_Stacks = eventPlayer.Conduit_Data[CONDUIT_COL_STACKS][Conduit_Tick_Index]
            Conduit_Total_Stacks += Conduit_Tick_Stacks
            damage(Conduit_Tick_Target, eventPlayer, Conduit_Tick_Stacks * FESKA_CONDUIT_BASE_DAMAGE + ceil(Conduit_Tick_Target.getMaxHealth() * FESKA_CONDUIT_MAX_HEALTH_PERCENT / 100))
        Conduit_Reduction = Conduit_Total_Stacks * FESKA_CONDUIT_COOLDOWN_REDUCTION
        Cooldown_Reduce_Buttons = FESKA_ABILITY_COOLDOWN_BUTTONS
        Cooldown_Reduce_Amount = Conduit_Reduction
        feskaReduceCooldowns()
        wait(0.032)
        eventPlayer.Is_Spawning_Derived_Damage = false
    if ruleCondition:
        loop()
