#!mainFile "../../../main.opy"

# damage() 派生的伤害事件 eventAbility 为空, 近战判定本身就挡住自我递归;
#!define FESKA_ONE_PUNCH_SHARE 0.75
#!define UPGRADE_ROW_ONE_PUNCH ["一拳超人", "禁用主副武器、所有技能与终极技能，只能近身攻击\n近身攻击附加自身最大生命值 75% 的伤害", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - One punch disable attacks":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.ONE_PUNCH in eventPlayer.Owned_Tech_Ids

    Target_Player = eventPlayer
    feskaApplyOnePunchAttackLocks()


rule "Feska - One punch melee damage":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.ONE_PUNCH in eventPlayer.Owned_Tech_Ids
    @Condition feskaOnePunchIsMelee(eventPlayer.getHero(), eventAbility)
    @Condition eventDamage > 0

    damage(victim, eventPlayer, eventPlayer.getMaxHealth() * FESKA_ONE_PUNCH_SHARE)
