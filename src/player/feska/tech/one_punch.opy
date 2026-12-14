#!mainFile "../../../main.opy"

# 一拳超人: 全部攻击方式禁用, 只留近身攻击。
# 技能启用状态会被换英雄/重生重置, 重放由 progression.opy 的属性恢复规则负责。
# damage() 派生的伤害事件 eventAbility 为空, MELEE 条件本身就挡住自我递归;
# 不加 Is_Spawning_Derived_Damage 开关, 否则同一帧挥击命中多只时只有第一只吃到加成。
#!define FESKA_ONE_PUNCH_SHARE 0.75
#!define UPGRADE_ROW_ONE_PUNCH ["一拳超人", "禁用主副武器、所有技能与终极技能，只能近身攻击\n近身攻击附加自身最大生命值 75% 的伤害", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - One punch disable attacks":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.ONE_PUNCH in eventPlayer.Owned_Tech_Ids

    eventPlayer.setPrimaryFireEnabled(false)
    eventPlayer.setSecondaryFireEnabled(false)
    eventPlayer.setAbility1Enabled(false)
    eventPlayer.setAbility2Enabled(false)
    eventPlayer.setUltEnabled(false)
    eventPlayer.setMeleeEnabled(true)


rule "Feska - One punch melee damage":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.ONE_PUNCH in eventPlayer.Owned_Tech_Ids
    @Condition eventAbility == Button.MELEE
    @Condition eventDamage > 0

    damage(victim, eventPlayer, eventPlayer.getMaxHealth() * FESKA_ONE_PUNCH_SHARE)
