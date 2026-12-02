#!mainFile "../../../main.opy"

# 浴血奋战: 造成伤害后回复 25＋18% 已损失生命值, 0.8 秒内置冷却。
# 主武器/副武器/近战命中都触发; 抽池英雄限制见 progression.opy 的 feskaBuildPool()。
# 狂战士禁疗期间不触发, 时间戳只在真正回复时推进。
#!define FESKA_BLOODBATH_FLAT 25
#!define FESKA_BLOODBATH_MISSING_HP_PERCENT 18
#!define FESKA_BLOODBATH_COOLDOWN 0.8
#!define UPGRADE_ROW_BLOODBATH ["浴血奋战", "造成伤害后回复25+18%已损失生命值", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, abilityIconString(Hero.REAPER, Button.ABILITY_2), []]

rule "Feska - Bloodbath":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.BLOODBATH in eventPlayer.Owned_Tech_Ids
    @Condition eventAbility in [Button.PRIMARY_FIRE, Button.SECONDARY_FIRE, Button.MELEE]
    @Condition eventDamage > 0
    @Condition eventPlayer.isAlive()
    @Condition getTotalTimeElapsed() >= eventPlayer.Bloodbath_Next_At
    @Condition not eventPlayer.Is_Berserk

    eventPlayer.Bloodbath_Next_At = getTotalTimeElapsed() + FESKA_BLOODBATH_COOLDOWN
    heal(eventPlayer, null, FESKA_BLOODBATH_FLAT + (eventPlayer.getMaxHealth() - eventPlayer.getHealth()) * FESKA_BLOODBATH_MISSING_HP_PERCENT / 100)
