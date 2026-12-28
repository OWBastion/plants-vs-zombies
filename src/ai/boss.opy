#!mainFile "../main.opy"

# 属性强化波次起(第 8 波)每波一只小 BOSS:
# - 独立生成, 占预留槽位 17, 不占普通僵尸配额, 不进入普通英雄队列;
# - 独立英雄池, 固定技能模式, 移动与攻击不走普通僵尸 AI;
# - 生命为本波普通僵尸缩放后的 3 倍, 不叠生命池/减伤修改器/不死状态。

rule "Boss - Spawn":
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition isBossWave()
    @Condition Boss_Hero != null
    @Condition Boss_Spawned_Wave != Current_Wave
    @Condition Boss_Player == null

    Boss_Spawned_Wave = Current_Wave
    createDummy(Boss_Hero, Team.1, BOSS_RESERVED_SLOT, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])


rule "Boss - Initialize":
    @Event eachPlayer
    @Team 1
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isDummy()
    @Condition not eventPlayer.Is_Boss
    @Condition Boss_Player == null
    @Condition Boss_Hero != null
    @Condition eventPlayer.getHero() == Boss_Hero
    @Condition eventPlayer.getSlot() == BOSS_RESERVED_SLOT
    @Condition Boss_Spawned_Wave == Current_Wave

    eventPlayer.Is_Boss = true
    Boss_Player = eventPlayer
    eventPlayer.disableRespawn()
    eventPlayer.startForcingName("小BOSS {0}".format(bossDisplayName()))
    eventPlayer.setMaxHealth(Zombie_Health_Percent * BOSS_HEALTH_MULTIPLIER)
    wait(0.016)
    if eventPlayer.isAlive():
        eventPlayer.setHealth(eventPlayer.getMaxHealth())
    bigMessage(getAllPlayers(), "小BOSS {0} 登场".format(bossDisplayName()))
    if Debug_Enabled:
        logToInspector("[BOSS] 第 {0} 波 生成 {1} 英雄 {2}".format(Current_Wave, bossDisplayName(), eventPlayer.getHero()))


rule "Boss - Defeated":
    @Event playerDied
    @Team 1
    @Condition eventPlayer.Is_Boss

    Boss_Player = null
    eventPlayer.Is_Boss = false
    bigMessage(getAllPlayers(), "小BOSS {0} 已被击败".format(bossDisplayName()))


# 重锤首领: 近战锤击, 目标拉开距离时冲锋。
rule "Boss - Reinhardt pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.REINHARDT

    while true:
        if zombieWeaponInRange():
            eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        if eventPlayer.Chase_Target_Player != null and eventPlayer.Chase_Target_Player.isAlive() and distance(eventPlayer, eventPlayer.Chase_Target_Player) >= 6 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1() and eventPlayer.isOnGround():
            eventPlayer.forceButtonPress(Button.ABILITY_1)
        wait(0.3, Wait.ABORT_WHEN_FALSE)


# 电击首领: 短程电击, 目标较远时喷射跳跃接近, 近距离放屏障。
rule "Boss - Winston pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.WINSTON

    while true:
        if zombieWeaponInRange():
            eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        if eventPlayer.Chase_Target_Player != null and eventPlayer.Chase_Target_Player.isAlive():
            if distance(eventPlayer, eventPlayer.Chase_Target_Player) > 8 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1() and eventPlayer.isOnGround():
                eventPlayer.forceButtonPress(Button.ABILITY_1)
            if distance(eventPlayer, eventPlayer.Chase_Target_Player) <= 12 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
        wait(0.5, Wait.ABORT_WHEN_FALSE)


# 岩石首领: 中距离岩石弹与屏障, 目标贴身时动能俘获。
rule "Boss - Sigma pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.SIGMA

    while true:
        if eventPlayer.Chase_Target_Player != null and eventPlayer.Chase_Target_Player.isAlive():
            if distance(eventPlayer, eventPlayer.Chase_Target_Player) <= 20 and eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0:
                eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
            if distance(eventPlayer, eventPlayer.Chase_Target_Player) <= 7 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
            if distance(eventPlayer, eventPlayer.Chase_Target_Player) > 8 and distance(eventPlayer, eventPlayer.Chase_Target_Player) <= 20 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
        wait(0.5, Wait.ABORT_WHEN_FALSE)


# 虹吸首领: 近距生化之握, 按冷却投出生化之球。
rule "Boss - Moira pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.MOIRA

    while true:
        if eventPlayer.Chase_Target_Player != null and eventPlayer.Chase_Target_Player.isAlive() and distance(eventPlayer, eventPlayer.Chase_Target_Player) <= 12:
            eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        if eventPlayer.Chase_Target_Player != null and eventPlayer.Chase_Target_Player.isAlive() and distance(eventPlayer, eventPlayer.Chase_Target_Player) <= 15 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_2)
            wait(0.2, Wait.IGNORE_CONDITION)
            eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
        wait(0.5, Wait.ABORT_WHEN_FALSE)
