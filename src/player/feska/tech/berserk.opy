#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_BERSERK ["狂战士之魂", "生命值降至 25% 时进入狂暴：获得 1000% 额外生命值且可自由移动\n期间获得禁疗，每秒损失 10% 最大生命值", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Berserk guard":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition Tech_Id.BERSERK in eventPlayer.Owned_Tech_Ids
    @Condition not eventPlayer.Is_Berserk
    @Condition not eventPlayer.Is_Berserk_Guard_Armed
    @Condition eventPlayer.isAlive()

    eventPlayer.Is_Berserk_Guard_Armed = true
    eventPlayer.setStatusEffect(null, Status.UNKILLABLE, 999999986991104)
    waitUntil(
        eventPlayer.getHealth() <= (
            eventPlayer.Base_Max_Health * (100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100
            + eventPlayer.Heartsteel_Flat_Health
            + 25 * eventPlayer.Bonus_By_Stat[Stat_Bonus.ARMOR]
        ) * 0.25
        or eventPlayer.Is_Berserk == true
        or not eventPlayer.isAlive()
        or not Is_Attack_Phase
        or Tech_Id.BERSERK not in eventPlayer.Owned_Tech_Ids,
        999999986991104
    )
    eventPlayer.Is_Berserk_Guard_Armed = false
    eventPlayer.clearStatusEffect(Status.UNKILLABLE)
    if (
        eventPlayer.isAlive()
        and eventPlayer.Is_Berserk == false
        and Is_Attack_Phase
        and Tech_Id.BERSERK in eventPlayer.Owned_Tech_Ids
        and eventPlayer.getHealth() <= (
            eventPlayer.Base_Max_Health * (100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100
            + eventPlayer.Heartsteel_Flat_Health
            + 25 * eventPlayer.Bonus_By_Stat[Stat_Bonus.ARMOR]
        ) * 0.25
    ):
        eventPlayer.Is_Berserk = true
        # 不可恢复生命池: 池随伤害耗尽后消失, 不改最大生命值, 亡语按死亡瞬间的 getMaxHealth() 结算不会被放大。
        Target_Player = eventPlayer
        Temp_Pool_Tag = Temp_Pool_Id.BERSERK
        Temp_Pool_Amount = ceil(10 * (
            eventPlayer.Base_Max_Health * (100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100
            + eventPlayer.Heartsteel_Flat_Health
            + 25 * eventPlayer.Bonus_By_Stat[Stat_Bonus.ARMOR]
        ))
        Temp_Pool_Expire = 0
        feskaAddTempPool()
        # 禁疗: 挡掉英雄治疗与模式治疗动作; 生命池创建不受影响。
        eventPlayer.setHealingReceived(0)
        eventPlayer.stopForcingThrottle()
        smallMessage(eventPlayer, "狂战士之魂：无法被治疗，每秒损失生命")


rule "Feska - Berserk drain":
    @Event eachPlayer
    @Team 2
    @Condition Is_Attack_Phase
    @Condition eventPlayer.Is_Berserk
    @Condition eventPlayer.isAlive()

    wait(1, Wait.ABORT_WHEN_FALSE)
    damage(
        eventPlayer,
        eventPlayer,
        ceil(11 * (
            eventPlayer.Base_Max_Health * (100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100
            + eventPlayer.Heartsteel_Flat_Health
            + 25 * eventPlayer.Bonus_By_Stat[Stat_Bonus.ARMOR]
        ) * 0.1)
    )
    if ruleCondition:
        loop()
