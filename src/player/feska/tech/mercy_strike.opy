#!mainFile "../../../main.opy"

# 辅助英雄限定, 抽池限制见 progression.opy 的 feskaBuildBasePool()。
# 500% 治疗强度 = 5 × (100 + 治疗强度加成): 基础 500 点, 每 +1% 治疗强度加 5 点。
# 雾子、生命之梭、莫伊拉的主武器治疗、伤害在副武器; 天使切到手枪后按当前武器开火。
# damage() 派生的伤害事件 eventAbility 为空, 不满足攻击/近战条件, 不会自我递归。
#!define FESKA_MERCY_STRIKE_HEALING_PERCENT 5
#!define UPGRADE_ROW_MERCY_STRIKE ["仁慈打击", "使用技能后，下一次攻击或近战附加 500% 治疗强度的额外伤害", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Mercy strike arm ability 1":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.MERCY_STRIKE in eventPlayer.Owned_Tech_Ids
    @Condition (eventPlayer.isUsingAbility1() or eventPlayer.getAbilityCooldown(Button.ABILITY_1) > 0)

    eventPlayer.Is_Mercy_Strike_Armed = true


rule "Feska - Mercy strike arm ability 2":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.MERCY_STRIKE in eventPlayer.Owned_Tech_Ids
    @Condition (eventPlayer.isUsingAbility2() or eventPlayer.getAbilityCooldown(Button.ABILITY_2) > 0)

    eventPlayer.Is_Mercy_Strike_Armed = true


rule "Feska - Mercy strike arm ultimate":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.MERCY_STRIKE in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.isUsingUltimate()

    eventPlayer.Is_Mercy_Strike_Armed = true


rule "Feska - Mercy strike hit":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.MERCY_STRIKE in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.Is_Mercy_Strike_Armed
    @Condition (eventAbility == Button.PRIMARY_FIRE or (eventAbility == Button.SECONDARY_FIRE and eventPlayer.getHero() in [Hero.KIRIKO, Hero.LIFEWEAVER, Hero.MERCY, Hero.MOIRA]) or feskaOnePunchIsMelee(eventPlayer.getHero(), eventAbility))
    @Condition eventDamage > 0

    eventPlayer.Is_Mercy_Strike_Armed = false
    playEffect(eventPlayer, DynamicEffect.DOOMFIST_RISING_UPPERCUT_IMPACT, Color.GREEN, victim, 0.5)
    damage(victim, eventPlayer, FESKA_MERCY_STRIKE_HEALING_PERCENT * (100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALING]))
