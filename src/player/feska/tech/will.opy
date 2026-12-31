#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_VICTORY_WILL ["胜利意志", "生命值首次低于 25% 时获得 8 秒无敌并恢复全部生命值", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Victory will":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isAlive()
    @Condition Tech_Id.VICTORY_WILL in eventPlayer.Owned_Tech_Ids
    @Condition not eventPlayer.Is_Berserk
    @Condition not eventPlayer.Victory_Will_Used_This_Wave
    @Condition eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.25

    eventPlayer.Victory_Will_Used_This_Wave = true
    heal(eventPlayer, eventPlayer, eventPlayer.getMaxHealth())
    eventPlayer.setStatusEffect(eventPlayer, Status.INVINCIBLE, 8)
    # 不写 max(原值, now + 8): wright 会把它编译成工坊导入不接受的「修改玩家变量 → 较大」操作。
    if getTotalTimeElapsed() + 8 > eventPlayer.Invincible_Effect_Until:
        eventPlayer.Invincible_Effect_Until = getTotalTimeElapsed() + 8
    smallMessage(eventPlayer, "胜利意志：8 秒无敌")
