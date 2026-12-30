#!mainFile "../main.opy"

# 属性强化波次起(第 8 波)每波一只小 BOSS:
# - 与普通僵尸共用配额: 有 BOSS 的波次为 1 只 BOSS + 配额减 1 只普通僵尸;
# - 英雄池按职责划分(坦克/输出/辅助), 每只 BOSS 存活时给普通僵尸提供一种角色光环;
# - 只找最近玩家交战和拖延, 不向脑子推进;
# - 技能与大招走各英雄的专属循环, 生命为本波普通僵尸缩放后的 3 倍。

#!define bossHasTarget() (eventPlayer.Chase_Target_Player != null and eventPlayer.Chase_Target_Player.isAlive())
#!define bossDistance() distance(eventPlayer, eventPlayer.Chase_Target_Player)
#!define bossUltReady() (eventPlayer.getUltCharge() == 100)


# 备战阶段与普通僵尸同时创建 BOSS, 确保 BOSS 英雄模型在首批模型(引擎拒绝第 4 种以后的新模型)内加载。
# 确认机器人真正入场后才标记 Is_Boss 并初始化; 被拒时每秒重试, 开波后前 50 秒兜底补生成。
rule "Boss - Spawn":
    @Condition isGameInProgress()
    @Condition not isAssemblingHeroes()
    @Condition isBossWave()
    @Condition Boss_Hero != null
    @Condition Boss_Player == null
    @Condition Boss_Spawned_Wave != zombieCurrentWave()
    @Condition not Is_Attack_Phase or Wave_Attack_Time_Left > 10

    Boss_Spawn_Target_Wave = zombieCurrentWave()
    while Boss_Player == null and Boss_Spawned_Wave != Boss_Spawn_Target_Wave and isGameInProgress() and not isAssemblingHeroes() and (not Is_Attack_Phase or Wave_Attack_Time_Left > 10):
        createDummy(Boss_Hero, Team.1, bossSlot(), random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
        wait(1, Wait.ABORT_WHEN_FALSE)
        if not ruleCondition:
            return
        Boss_Spawn_Candidates = getPlayers(Team.1).filter(lambda player: player.getSlot() == bossSlot() and player.getHero() == Boss_Hero and not player.Is_Boss)
        if len(Boss_Spawn_Candidates) == 0:
            Boss_Spawn_Candidates = getPlayers(Team.1).filter(lambda player: player.getHero() == Boss_Hero and not player.Is_Boss)
        if len(Boss_Spawn_Candidates) > 0:
            Boss_Player = Boss_Spawn_Candidates[0]
            Boss_Spawned_Wave = Boss_Spawn_Target_Wave

    if Boss_Player == null:
        return

    Boss_Player.Is_Boss = true
    Boss_Player.Boss_Anchored = false
    Boss_Player.disableRespawn()
    if not Is_Attack_Phase:
        Boss_Player.setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
    Boss_Player.startScalingSize(BOSS_SCALE, false)
    waitUntil(Wave_Prep_Time_Left <= Wave_Prep_Duration - 1 or Is_Attack_Phase, 5)
    Boss_Player.setMaxHealth(Zombie_Health_Percent * BOSS_HEALTH_MULTIPLIER)
    wait(0.016)
    if Boss_Player.isAlive():
        Boss_Player.setHealth(Boss_Player.getMaxHealth())
    Boss_Player.setUltCharge(0)
    Boss_Ult_Ready_At = getTotalTimeElapsed() + BOSS_ULT_INITIAL_DELAY
    if bossRole(Boss_Hero) == BOSS_ROLE_DAMAGE:
        startDamageModification(getPlayers(Team.2), getPlayers(Team.1), 100 + BOSS_DAMAGE_BONUS_PERCENT, DamageReeval.RECEIVERS_AND_DAMAGERS)
        Boss_Damage_Modification_Id = getLastDamageModification()
    if Debug_Enabled:
        enableInspector()
        logToInspector("[BOSS] 第 {0} 波 英雄 {1} 职责 {2} 已生成".format(zombieCurrentWave(), Boss_Player.getHero(), bossRole(Boss_Hero)))


rule "Boss - Defeated":
    @Event playerDied
    @Team 1
    @Condition eventPlayer.Is_Boss

    Boss_Player = null
    if Boss_Damage_Modification_Id != null:
        stopDamageModification(Boss_Damage_Modification_Id)
        Boss_Damage_Modification_Id = null
    if bossRole(Boss_Hero) == BOSS_ROLE_TANK:
        Player_List = getPlayers(Team.1).filter(lambda player: not player.Is_Boss and player.Boss_Armor_Pool != null)
        for Loop_Index in range(len(Player_List)):
            if Player_List[Loop_Index].isAlive():
                removeHealthPool(Player_List[Loop_Index].Boss_Armor_Pool)
            Player_List[Loop_Index].Boss_Armor_Pool = null


rule "Boss - Refill ultimate":
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition Boss_Player != null
    @Condition Boss_Player.isAlive()
    @Condition getTotalTimeElapsed() >= Boss_Ult_Ready_At
    @Condition not Boss_Player.isUsingUltimate()
    @Condition Boss_Player.getUltCharge() < 100

    Boss_Player.setUltCharge(100)


# 坦克职责: 普通僵尸获得最大生命 20% 的临时护甲池; BOSS 阵亡时立即移除。
rule "Boss - Tank armor aura":
    @Event eachPlayer
    @Team 1
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isDummy()
    @Condition not eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.Zombie_Health_Applied_Percent == Zombie_Health_Percent
    @Condition Boss_Player != null
    @Condition Boss_Player.isAlive()
    @Condition bossRole(Boss_Hero) == BOSS_ROLE_TANK
    @Condition eventPlayer.Boss_Armor_Pool == null

    eventPlayer.addHealthPool(Health.ARMOR, ceil(eventPlayer.getMaxHealth() * BOSS_TANK_ARMOR_PERCENT / 100), true, false)
    eventPlayer.Boss_Armor_Pool = getLastCreatedHealthPool()


rule "Boss - Reset armor pool on zombie death":
    @Event playerDied
    @Team 1
    @Condition not eventPlayer.Is_Boss
    @Condition eventPlayer.Boss_Armor_Pool != null

    eventPlayer.Boss_Armor_Pool = null


# 辅助职责: 普通僵尸每秒回复最大生命 2%。
rule "Boss - Support regeneration":
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition Boss_Player != null
    @Condition Boss_Player.isAlive()
    @Condition bossRole(Boss_Hero) == BOSS_ROLE_SUPPORT

    while true:
        wait(1, Wait.ABORT_WHEN_FALSE)
        Player_List = getLivingPlayers(Team.1).filter(lambda player: not player.Is_Boss)
        for Loop_Index in range(len(Player_List)):
            heal(Player_List[Loop_Index], Boss_Player, Player_List[Loop_Index].getMaxHealth() * BOSS_SUPPORT_REGEN_PERCENT / 100)


rule "Boss - Face target":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.getHero() != Hero.KIRIKO
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase

    while true:
        if bossHasTarget():
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Chase_Target_Player.getEyePosition() - vect(0, 0.3, 0)), 360)
        wait(0.2, Wait.ABORT_WHEN_FALSE)


# 拉玛刹(坦克): 抗线推进, 循环虚空屏障、E 引力涡旋与复仇形态, 近身释放大招。
rule "Boss - Ramattra pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.RAMATTRA

    while true:
        if bossHasTarget():
            if bossDistance() <= 18 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
                eventPlayer.forceButtonPress(Button.ABILITY_2)
            if bossUltReady() and bossDistance() <= 12:
                Boss_Ult_Ready_At = getTotalTimeElapsed() + BOSS_ULT_INTERVAL
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                eventPlayer.forceButtonPress(Button.ULTIMATE)
                wait(1.5, Wait.IGNORE_CONDITION)
            elif bossDistance() <= 6:
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
        wait(0.35, Wait.ABORT_WHEN_FALSE)


rule "Boss - Ramattra Nemesis cycle":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.RAMATTRA

    wait(3, Wait.ABORT_WHEN_FALSE)
    while true:
        if bossHasTarget() and bossDistance() <= 14 and not eventPlayer.isUsingUltimate() and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1():
            eventPlayer.forceButtonPress(Button.ABILITY_1)
        wait(8, Wait.ABORT_WHEN_FALSE)


# 渣客女王(坦克): 快速推进, 战吼加速全队、E 斧击近战、副武器飞刀消耗, 大招突进。
rule "Boss - Junker Queen pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.JUNKER_QUEEN

    while true:
        if bossHasTarget():
            if bossUltReady() and bossDistance() <= 8:
                Boss_Ult_Ready_At = getTotalTimeElapsed() + BOSS_ULT_INTERVAL
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.forceButtonPress(Button.ULTIMATE)
                wait(1.2, Wait.IGNORE_CONDITION)
            elif bossDistance() <= 5 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.forceButtonPress(Button.ABILITY_2)
                wait(0.5, Wait.ABORT_WHEN_FALSE)
            if bossDistance() <= 14 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
            if bossDistance() <= 9:
                eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        wait(0.3, Wait.ABORT_WHEN_FALSE)


# 哈德逊(输出): 防御性输出, E 大摆拳击退近身目标, 副武器挡雨伞无敌格挡并击退, 大招致盲。
rule "Boss - Hudson pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.HUDSON

    while true:
        if bossHasTarget():
            if bossUltReady() and bossDistance() <= 18:
                Boss_Ult_Ready_At = getTotalTimeElapsed() + BOSS_ULT_INTERVAL
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.forceButtonPress(Button.ULTIMATE)
                wait(1.2, Wait.IGNORE_CONDITION)
            elif bossDistance() <= 8 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.forceButtonPress(Button.ABILITY_2)
                wait(0.9, Wait.ABORT_WHEN_FALSE)
            elif bossDistance() <= 7 and eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
                wait(2.05, Wait.ABORT_WHEN_FALSE)
            elif bossDistance() <= 16:
                eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        wait(0.25, Wait.ABORT_WHEN_FALSE)


# 秩序之光(输出): 摄像头骚扰、能量球远程输出, 大招光子屏障分割玩家射击线。
rule "Boss - Symmetra pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.SYMMETRA

    while true:
        if bossHasTarget():
            if bossUltReady() and bossDistance() <= 16:
                Boss_Ult_Ready_At = getTotalTimeElapsed() + BOSS_ULT_INTERVAL
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                eventPlayer.forceButtonPress(Button.ULTIMATE)
                wait(1.5, Wait.IGNORE_CONDITION)
            elif bossDistance() <= 8:
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
                wait(0.65, Wait.ABORT_WHEN_FALSE)
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
        wait(0.2, Wait.ABORT_WHEN_FALSE)


rule "Boss - Symmetra turrets":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.SYMMETRA

    wait(1.5, Wait.ABORT_WHEN_FALSE)
    while true:
        if bossHasTarget() and bossDistance() <= 20 and eventPlayer.getAbilityCharge(Button.ABILITY_1) > 0:
            eventPlayer.forceButtonPress(Button.ABILITY_1)
            wait(2, Wait.ABORT_WHEN_FALSE)
        wait(1, Wait.ABORT_WHEN_FALSE)


rule "Boss - Symmetra turret recharge":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.SYMMETRA

    wait(8, Wait.ABORT_WHEN_FALSE)
    while true:
        if bossHasTarget() and eventPlayer.getAbilityCharge(Button.ABILITY_1) == 0:
            eventPlayer.setAbilityCooldown(Button.ABILITY_1, 0)
        wait(6, Wait.ABORT_WHEN_FALSE)


# 美(输出): 冰墙与暴雪分割战场, 低血量急冻回血, 近程冰霜/远程冰锥输出。
rule "Boss - Mei pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.MEI

    while true:
        if bossHasTarget():
            if bossUltReady() and bossDistance() <= 10:
                Boss_Ult_Ready_At = getTotalTimeElapsed() + BOSS_ULT_INTERVAL
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                eventPlayer.forceButtonPress(Button.ULTIMATE)
                wait(1.5, Wait.IGNORE_CONDITION)
            elif eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.45 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                eventPlayer.forceButtonPress(Button.ABILITY_2)
                wait(4, Wait.ABORT_WHEN_FALSE)
            else:
                if bossDistance() <= 11 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1():
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
                    wait(0.6, Wait.ABORT_WHEN_FALSE)
                if bossDistance() <= 8:
                    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                    eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
                else:
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                    if eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0:
                        eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
        wait(0.3, Wait.ABORT_WHEN_FALSE)


#!define bossKirikoInjuredAllies(radius, hpPercent) getLivingPlayers(Team.1).filter(lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= radius and player.getHealth() <= player.getMaxHealth() * hpPercent)
#!define bossKirikoLowestHpAlly() sorted(bossKirikoInjuredAllies(25, 92), lambda player: player.getHealth() / player.getMaxHealth())[0]


# 雾子(辅助): 灵狐加速僵尸推进, 铃铛保护周围僵尸, 治疗御札奶队友; 副武器苦无直接禁用, 不攻击玩家。
# 雾子主武器(PRIMARY_FIRE)是治疗御札, 副武器(SECONDARY_FIRE)才是苦无。
rule "Boss - Kiriko pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.KIRIKO

    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    eventPlayer.setSecondaryFireEnabled(false)
    eventPlayer.setPrimaryFireEnabled(true)
    while true:
        if bossUltReady() and not eventPlayer.isUsingUltimate():
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            if bossHasTarget():
                eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Chase_Target_Player.getEyePosition()), 360)
            # 后摇中单击可能被引擎吞掉, 按住大招键跨多帧触发; 确认能量消耗后再排下一次补能量时间。
            eventPlayer.startForcingButton(Button.ULTIMATE)
            wait(0.3, Wait.IGNORE_CONDITION)
            eventPlayer.stopForcingButton(Button.ULTIMATE)
            waitUntil(eventPlayer.getUltCharge() < 100, 1.5)
            if eventPlayer.getUltCharge() < 100:
                Boss_Ult_Ready_At = getTotalTimeElapsed() + BOSS_ULT_INTERVAL
            wait(0.8, Wait.ABORT_WHEN_FALSE)
        elif eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and (len(bossKirikoInjuredAllies(12, 80)) > 0 or eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.8 or (bossHasTarget() and bossDistance() <= 12)):
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            if len(bossKirikoInjuredAllies(25, 92)) > 0:
                eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), bossKirikoLowestHpAlly().getEyePosition()), 360)
            elif bossHasTarget():
                eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Chase_Target_Player.getEyePosition()), 360)
            wait(0.3, Wait.ABORT_WHEN_FALSE)
            eventPlayer.forceButtonPress(Button.ABILITY_2)
            wait(0.8, Wait.ABORT_WHEN_FALSE)
        elif len(bossKirikoInjuredAllies(25, 92)) > 0:
            # 治疗御札按面朝方向窄锥锁定队友, 先转向血量比例最低的队友再引导。
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), bossKirikoLowestHpAlly().getEyePosition()), 360)
            wait(0.35, Wait.ABORT_WHEN_FALSE)
            eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            wait(0.7, Wait.ABORT_WHEN_FALSE)
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            wait(0.2, Wait.ABORT_WHEN_FALSE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            if bossHasTarget():
                eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Chase_Target_Player.getEyePosition()), 360)
            wait(0.3, Wait.ABORT_WHEN_FALSE)


# 卢西奥(辅助): 进入光环距离后固定站位, 只切换速度歌、按冷却强音和释放音障。
rule "Boss - Lucio pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.LUCIO

    eventPlayer.forceButtonPress(Button.ABILITY_1)
    wait(0.5, Wait.ABORT_WHEN_FALSE)
    while true:
        if bossHasTarget():
            if bossUltReady() and bossDistance() <= 22:
                Boss_Ult_Ready_At = getTotalTimeElapsed() + BOSS_ULT_INTERVAL
                eventPlayer.forceButtonPress(Button.ULTIMATE)
                wait(1.2, Wait.IGNORE_CONDITION)
            if bossDistance() <= 18 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
        wait(0.5, Wait.ABORT_WHEN_FALSE)
