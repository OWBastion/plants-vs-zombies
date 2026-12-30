#!mainFile "../main.opy"

# 属性强化波次起(第 8 波)每波一只小 BOSS:
# - 与普通僵尸共用配额: 有 BOSS 的波次为 1 只 BOSS + 配额减 1 只普通僵尸;
# - 英雄池按职责划分(坦克/输出/辅助), 每只 BOSS 存活时给普通僵尸提供一种角色光环;
# - 只找最近玩家交战和拖延, 不向脑子推进;
# - 技能与大招走各英雄的专属循环, 生命为本波普通僵尸缩放后的 10 倍, 受到伤害固定为 50%。

# Boss_Target_Player / Boss_Target_Distance 由各 BOSS 循环每轮开头统一刷新一次, 分支里直接读缓存不重复算距离。
#!define bossHasTarget() (eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive())
#!define bossDistance() eventPlayer.Boss_Target_Distance
#!define bossUltReady() (eventPlayer.getUltCharge() == 100)


# 备战开始与普通僵尸同时创建 BOSS(使用 -1 自动分配空栏位), 通过前后玩家快照精确识别本次新建机器人。
# 与普通僵尸共享模型以复用已加载的英雄模型(受皮肤组合上限时不再被当作新模型拒绝), 失败每 0.5 秒重试。
rule "Boss - Spawn":
    @Condition isGameInProgress()
    @Condition not isAssemblingHeroes()
    @Condition isBossWave()
    @Condition Boss_Hero != null
    @Condition Boss_Player == null
    @Condition Boss_Spawned_Wave != zombieCurrentWave()
    @Condition not Is_Attack_Phase or Wave_Attack_Time_Left > 10

    Boss_Spawn_Target_Wave = zombieCurrentWave()
    Boss_Spawn_Fail_Count = 0
    while Boss_Player == null and Boss_Spawned_Wave != Boss_Spawn_Target_Wave and isGameInProgress() and not isAssemblingHeroes() and (not Is_Attack_Phase or Wave_Attack_Time_Left > 10):
        Boss_Pre_Spawn_Players = getPlayers(Team.1)
        createDummy(Boss_Hero, Team.1, -1, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
        wait(0.5, Wait.ABORT_WHEN_FALSE)
        if not ruleCondition:
            return
        Boss_Spawn_Candidates = getPlayers(Team.1).filter(lambda player: not player.Is_Boss and not (player in Boss_Pre_Spawn_Players) and player.getHero() == Boss_Hero)
        if len(Boss_Spawn_Candidates) > 0:
            Boss_Player = Boss_Spawn_Candidates[0]
            Boss_Spawned_Wave = Boss_Spawn_Target_Wave
        else:
            Boss_Spawn_Fail_Count += 1
            if Boss_Spawn_Fail_Count >= 4 and getNumberOfPlayers(Team.1) > 0 and getNumberOfHeroes(Boss_Hero, Team.1) == 0:
                Boss_Hero = random.choice(getPlayers(Team.1)).getHero()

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
    Boss_Player.setDamageReceived(BOSS_DAMAGE_RECEIVED_PERCENT)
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


# 所有 BOSS 统一的大招规则: 独立按大招, 不打断也不与普攻/技能循环互斥; 按住跨多帧防后摇吞键, 确认能量消耗后再排下次补能量。
rule "Boss - Use Ultimate":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition bossUltReady()
    @Condition not eventPlayer.isUsingUltimate()
    @Condition getClosestPlayer(eventPlayer, Team.2) != null
    @Condition getClosestPlayer(eventPlayer, Team.2).isAlive()
    @Condition distance(eventPlayer, getClosestPlayer(eventPlayer, Team.2)) <= bossUltRange(eventPlayer.getHero())

    eventPlayer.startForcingButton(Button.ULTIMATE)
    wait(0.3, Wait.IGNORE_CONDITION)
    eventPlayer.stopForcingButton(Button.ULTIMATE)
    waitUntil(eventPlayer.getUltCharge() < 100, 1.5)
    if eventPlayer.getUltCharge() < 100:
        Boss_Ult_Ready_At = getTotalTimeElapsed() + BOSS_ULT_INTERVAL
    wait(0.8, Wait.ABORT_WHEN_FALSE)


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
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition() - vect(0, 0.3, 0)), 360)
        wait(0.2, Wait.ABORT_WHEN_FALSE)


# 拉玛刹(坦克): 技能1(天罚)0 冷却, 由本循环把控变身节奏, 交战时非天罚即变身、近常驻天罚猛拳;
# 智械间隙射法杖、冷却好时右键点放虚空屏障掩护, E 吞噬漩涡按冷却丢出; 不常驻按住铁臂避免减速。
rule "Boss - Ramattra pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.RAMATTRA

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            if eventPlayer.isUsingAbility1():
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                if bossDistance() <= 10:
                    eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
                else:
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                if bossDistance() <= 25 and not eventPlayer.isUsingAbility2():
                    eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
                else:
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                if eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0 and bossDistance() <= 20 and not eventPlayer.isUsingAbility2():
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                    eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
                    wait(0.4, Wait.ABORT_WHEN_FALSE)
            if bossDistance() <= 18 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
                eventPlayer.forceButtonPress(Button.ABILITY_2)
            if not eventPlayer.isUsingAbility1() and not eventPlayer.isUsingUltimate() and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.forceButtonPress(Button.ABILITY_1)
                wait(0.4, Wait.ABORT_WHEN_FALSE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
        wait(0.3, Wait.ABORT_WHEN_FALSE)


# 渣客女王(坦克): 快速推进, 战吼加速全队、E 斧击近战、副武器飞刀消耗。
rule "Boss - Junker Queen pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.JUNKER_QUEEN

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            if bossDistance() <= 5 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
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


# 哈德逊(输出): 防御性输出, E 大摆拳击退近身目标, 副武器挡雨伞无敌格挡并击退。
rule "Boss - Hudson pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.HUDSON

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            if bossDistance() <= 8 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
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


# 秩序之光(输出): 摄像头骚扰、能量球远程输出。
rule "Boss - Symmetra pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.SYMMETRA

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            if bossDistance() <= 8:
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
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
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
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        # 摄像头是充能技能, setAbilityCooldown 不会恢复层数, 用 setAbilityCharge 补层。
        if bossHasTarget() and eventPlayer.getAbilityCharge(Button.ABILITY_1) < 3:
            eventPlayer.setAbilityCharge(Button.ABILITY_1, eventPlayer.getAbilityCharge(Button.ABILITY_1) + 1)
        wait(6, Wait.ABORT_WHEN_FALSE)


# 美(输出): 技能1(ABILITY_1)是急冻冰箱, 技能2(ABILITY_2)才是冰墙; 低血开冰箱回血, 平时冰墙分割战场、冰霜/冰锥输出。
rule "Boss - Mei pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.MEI

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.45 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1():
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                eventPlayer.forceButtonPress(Button.ABILITY_1)
                # 急冻持续 4 秒且期间无法行动, 等满 4.2 秒再进入下一轮。
                wait(4.2, Wait.ABORT_WHEN_FALSE)
            elif bossDistance() <= 20 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                eventPlayer.forceButtonPress(Button.ABILITY_2)
                # 兼容冰墙预览确认模式: 补一次左键确认; 若已直接放置则只是空喷一下冰霜。
                wait(0.3, Wait.ABORT_WHEN_FALSE)
                eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
                wait(0.9, Wait.ABORT_WHEN_FALSE)
            else:
                if bossDistance() <= 10:
                    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                    eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
                else:
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                    # 冰锥前摇 0.4 秒、射速间隔 0.8 秒, 按攻击间隔节奏点射避免按键被前摇吞掉。
                    eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
                    wait(0.85, Wait.ABORT_WHEN_FALSE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
        wait(0.3, Wait.ABORT_WHEN_FALSE)


#!define bossKirikoInjuredAllies(radius, hpPercent) getLivingPlayers(Team.1).filter(lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= radius and player.getHealth() <= player.getMaxHealth() * hpPercent)
#!define bossKirikoLowestHpAlly() sorted(bossKirikoInjuredAllies(25, 92), lambda player: player.getHealth() / player.getMaxHealth())[0]


# 雾子(辅助): 铃铛保护周围僵尸, 治疗御札奶队友; 主武器(PRIMARY_FIRE)是御札、副武器(SECONDARY_FIRE)是苦无, 不按苦无键所以不会攻击玩家。
rule "Boss - Kiriko pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.KIRIKO

    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and (len(bossKirikoInjuredAllies(12, 80)) > 0 or eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.8 or (bossHasTarget() and bossDistance() <= 12)):
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            if len(bossKirikoInjuredAllies(25, 92)) > 0:
                eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), bossKirikoLowestHpAlly().getEyePosition()), 360)
            elif bossHasTarget():
                eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition()), 360)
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
                eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition()), 360)
            wait(0.3, Wait.ABORT_WHEN_FALSE)


# 卢西奥(辅助): 进入光环距离后固定站位, 按冷却强音; 切歌由独立规则按随机间隔来回切换。
rule "Boss - Lucio pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.LUCIO

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            if bossDistance() <= 18 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
        wait(0.5, Wait.ABORT_WHEN_FALSE)


# 卢西奥切歌(技能1 Crossfade): 每隔随机几秒按一次, 在治疗歌与加速歌之间来回切换。
rule "Boss - Lucio crossfade":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.LUCIO

    while true:
        wait(random.uniform(3, 7), Wait.ABORT_WHEN_FALSE)
        if not eventPlayer.isUsingUltimate():
            eventPlayer.forceButtonPress(Button.ABILITY_1)
