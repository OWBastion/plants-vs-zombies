#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_REACTIVE ["反应装甲", "获得 100 + 10% 最大生命值护甲；护甲未被击穿时，眩晕攻击者 1.2 秒", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

# 眩晕内置冷却, 按持有者计时。
playervar Reactive_Stun_Next_At

rule "Feska - Reactive armor":
    @Event playerTookDamage
    @Team 2
    @Condition Tech_Id.REACTIVE in eventPlayer.Owned_Tech_Ids
    @Condition attacker != null
    @Condition attacker != eventPlayer
    # 护甲为 0 即被击穿, 不再眩晕。0.32 秒内置冷却限制多段攻击连续触发。
    @Condition eventPlayer.getHealthOfType(Health.ARMOR) > 0
    @Condition getTotalTimeElapsed() >= eventPlayer.Reactive_Stun_Next_At

    eventPlayer.Reactive_Stun_Next_At = getTotalTimeElapsed() + 0.32
    attacker.setStatusEffect(eventPlayer, Status.STUNNED, 1.2)


rule "Feska - Reactive armor pool":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.REACTIVE in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.isAlive()
    @Condition Temp_Pool_Id.REACTIVE not in eventPlayer.Temp_Pool_Ids

    Target_Player = eventPlayer
    feskaApplyReactivePool()


rule "Feska - Reactive armor rebuild":
    @Event eachPlayer
    @Team 2
    @Condition isGameInProgress()
    @Condition Tech_Id.REACTIVE in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.isAlive()
    @Condition not Is_Attack_Phase

    Target_Player = eventPlayer
    feskaApplyReactivePool()
