#!mainFile "../../../main.opy"

# 工坊没有"击飞"状态, 用向上的 Apply Impulse 把僵尸掀起来。
# damage() 派生的伤害事件 eventAbility 为空, 近战条件本身就挡住了自我递归。
#!define FESKA_UPPERCUT_LAUNCH_SPEED 7.5
#!define FESKA_UPPERCUT_BACKWARD_IMPULSE 3.5
#!define FESKA_UPPERCUT_DAMAGE_PERCENT 6
#!define UPGRADE_ROW_UPPERCUT ["上勾拳", "近战造成伤害时击飞敌人，并造成其最大生命值 6% 的额外伤害", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Uppercut":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.UPPERCUT in eventPlayer.Owned_Tech_Ids
    @Condition feskaOnePunchIsMelee(eventPlayer.getHero(), eventAbility)
    @Condition eventDamage > 0

    victim.applyImpulse(Vector.UP, FESKA_UPPERCUT_LAUNCH_SPEED, Relativity.TO_PLAYER)
    victim.applyImpulse(worldVector(Vector.BACKWARD, attacker, Transform.ROTATION), FESKA_UPPERCUT_BACKWARD_IMPULSE, Relativity.TO_WORLD)
    playEffect(getAllPlayers(), DynamicEffect.DOOMFIST_RISING_UPPERCUT_LEAP, Color.YELLOW, eventPlayer.getPosition(), 100)
    playEffect(getAllPlayers(), DynamicEffect.DOOMFIST_RISING_UPPERCUT_LEAP_SOUND, null, eventPlayer.getPosition(), 100)
    playEffect(getAllPlayers(), DynamicEffect.DOOMFIST_RISING_UPPERCUT_IMPACT, Color.YELLOW, victim.getPosition(), 100)
    playEffect(getAllPlayers(), DynamicEffect.DOOMFIST_RISING_UPPERCUT_IMPACT_SOUND, null, victim.getPosition(), 100)
    damage(victim, eventPlayer, ceil(victim.getMaxHealth() * FESKA_UPPERCUT_DAMAGE_PERCENT / 100))
