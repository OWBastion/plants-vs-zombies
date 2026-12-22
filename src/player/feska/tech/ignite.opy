#!mainFile "../../../main.opy"

#!define FESKA_IGNITE_HERO_POOL [Hero.ANA, Hero.REINHARDT, Hero.HANZO, Hero.EMRE, Hero.SIERRA, Hero.CASSIDY, Hero.SIGMA]
#!define FESKA_IGNITE_PERCENT 8
#!define FESKA_IGNITE_SECONDS 3
#!define UPGRADE_ROW_IGNITE ["技能强化：灼蚀", "E 技能造成伤害时施加持续 3 秒的灼烧：每秒造成目标最大生命值 8% 的伤害", UPGRADE_KIND_SKILL, 0, 1, 0, 0, 0, FESKA_IGNITE_HERO_POOL]

rule "Feska - Ignite on ability 2 damage":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.IGNITE in eventPlayer.Owned_Tech_Ids
    @Condition eventAbility == Button.ABILITY_2
    @Condition eventPlayer.getHero() in FESKA_IGNITE_HERO_POOL
    @Condition not eventPlayer.Is_Spawning_Derived_Damage

    victim.setStatusEffect(eventPlayer, Status.BURNING, FESKA_IGNITE_SECONDS)
    victim.startDamageOverTime(eventPlayer, FESKA_IGNITE_SECONDS, ceil(victim.getMaxHealth() * FESKA_IGNITE_PERCENT / 100))
