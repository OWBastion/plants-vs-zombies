#!mainFile "../../../main.opy"

# 近战连击: 近战命中追加固定伤害, 每次命中叠一层, 3 秒未命中清空。
# 近战武器英雄的 PRIMARY_FIRE 命中同样计入; damage() 派生伤害的 eventAbility 为空, 不会自我递归。
#!define FESKA_MELEE_COMBO_DAMAGE 15
#!define FESKA_MELEE_COMBO_MAX_STACKS 5
#!define FESKA_MELEE_COMBO_WINDOW 3
#!define UPGRADE_ROW_MELEE_COMBO ["近战连击", "近战命中追加伤害，每次命中叠加 15 点，最多 5 层\n3 秒未命中清空层数", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, abilityIconString(Hero.REINHARDT, Button.PRIMARY_FIRE), []]

rule "Feska - Melee combo":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.MELEE_COMBO in eventPlayer.Owned_Tech_Ids
    @Condition (eventAbility == Button.MELEE or (eventAbility == Button.PRIMARY_FIRE and eventPlayer.getHero() in FESKA_MELEE_WEAPON_HEROES))
    @Condition eventDamage > 0
    @Condition eventPlayer.isAlive()

    if getTotalTimeElapsed() > eventPlayer.Melee_Combo_Expires_At:
        eventPlayer.Melee_Combo_Stacks = 0
    eventPlayer.Melee_Combo_Stacks = min(eventPlayer.Melee_Combo_Stacks + 1, FESKA_MELEE_COMBO_MAX_STACKS)
    eventPlayer.Melee_Combo_Expires_At = getTotalTimeElapsed() + FESKA_MELEE_COMBO_WINDOW
    damage(victim, eventPlayer, FESKA_MELEE_COMBO_DAMAGE * eventPlayer.Melee_Combo_Stacks)
