#!mainFile "../../../main.opy"

# 浴血奋战: 近战命中回复固定生命 + 可计生命百分比, 2 秒一次。
# 只认 MELEE 键与近战武器英雄的 PRIMARY_FIRE, 与亮出你的剑的按比例吸血区分。
# 狂战士禁疗期间不触发, 时间戳只在真正回复时推进。
#!define FESKA_BLOODBATH_FLAT 20
#!define FESKA_BLOODBATH_MAX_HP_PERCENT 2
#!define FESKA_BLOODBATH_COOLDOWN 2
#!define UPGRADE_ROW_BLOODBATH ["浴血奋战", "近战命中回复 20 点＋2% 最大生命值，2 秒一次", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, abilityIconString(Hero.REAPER, Button.ABILITY_2), []]

rule "Feska - Bloodbath":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.BLOODBATH in eventPlayer.Owned_Tech_Ids
    @Condition (eventAbility == Button.MELEE or (eventAbility == Button.PRIMARY_FIRE and eventPlayer.getHero() in FESKA_MELEE_WEAPON_HEROES))
    @Condition eventDamage > 0
    @Condition eventPlayer.isAlive()
    @Condition getTotalTimeElapsed() >= eventPlayer.Bloodbath_Next_At
    @Condition not eventPlayer.Is_Berserk

    eventPlayer.Bloodbath_Next_At = getTotalTimeElapsed() + FESKA_BLOODBATH_COOLDOWN
    heal(eventPlayer, null, FESKA_BLOODBATH_FLAT + feskaMaxHealth(eventPlayer) * FESKA_BLOODBATH_MAX_HP_PERCENT / 100)
