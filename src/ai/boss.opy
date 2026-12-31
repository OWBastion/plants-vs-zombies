#!mainFile "../main.opy"

# 属性强化波次起(第 8 波)每波一只小 BOSS:
# - 不额外 createDummy 抢英雄模型名额: 每波直接把本波第一只已刷出的普通僵尸晋升为 BOSS;
# - 与普通僵尸共用配额: BOSS 在场时普通僵尸补到配额减 1, 总压力不变, BOSS 阵亡后不重复晋升并补回普通僵尸;
# - 晋升时仅对该 BOSS 玩家放开武器/技能/大招开关, 按真实职责给普通僵尸提供坦克护甲/增伤/回血光环;
# - 只找最近玩家交战和拖延, 不向脑子推进;
# - 技能与大招走各英雄的专属循环, 生命为本波普通僵尸缩放后的 10 倍, 受到伤害固定为 50%。

# Boss_Target_Player / Boss_Target_Distance 由各 BOSS 循环每轮开头统一刷新一次, 分支里直接读缓存不重复算距离。
#!define bossHasTarget() (eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive())
#!define bossDistance() eventPlayer.Boss_Target_Distance
#!define bossUltReady() (eventPlayer.getUltCharge() == 100)


# 每波第一只普通僵尸入场即被钦定为 BOSS: 先原子占位设置 Is_Boss/Boss_Player 再改开关, 其它实例不会再重复晋升。
# 不再额外 createDummy, BOSS 复用首只僵尸已加载的英雄模型, 不受独特英雄皮肤组合上限影响, 也不会与后续普通僵尸同质化。
rule "Boss - Promote first zombie":
    @Event eachPlayer
    @Team 1
    @Condition isGameInProgress()
    @Condition eventPlayer.isDummy()
    @Condition not eventPlayer.Is_Boss
    @Condition isBossWave()
    @Condition Boss_Player == null
    @Condition Boss_Spawned_Wave != zombieCurrentWave()
    @Condition not isAssemblingHeroes()
    @Condition not Is_Attack_Phase or Wave_Attack_Time_Left > 10

    Boss_Player = eventPlayer
    Boss_Spawned_Wave = zombieCurrentWave()
    Boss_Hero = eventPlayer.getHero()
    eventPlayer.Is_Boss = true
    eventPlayer.Boss_Anchored = false
    eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
    eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    eventPlayer.stopForcingButton(Button.ABILITY_1)
    eventPlayer.setPrimaryFireEnabled(true)
    eventPlayer.setSecondaryFireEnabled(true)
    eventPlayer.setAbility1Enabled(true)
    eventPlayer.setAbility2Enabled(true)
    eventPlayer.setUltEnabled(true)
    eventPlayer.disableRespawn()
    if not Is_Attack_Phase:
        eventPlayer.setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
    eventPlayer.startScalingSize(BOSS_SCALE, false)


# BOSS 生命/受伤/初始充能与输出光环独立初始化: 条件只依赖 Is_Boss 与存活, 不会因 Boss_Player 已赋值而自中止。
rule "Boss - Initialize":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition isGameInProgress()

    waitUntil(Wave_Prep_Time_Left <= Wave_Prep_Duration - 1 or Is_Attack_Phase, 5)
    if eventPlayer.isAlive():
        eventPlayer.setMaxHealth(Zombie_Health_Percent * BOSS_HEALTH_MULTIPLIER)
        eventPlayer.setDamageReceived(BOSS_DAMAGE_RECEIVED_PERCENT)
        wait(0.016, Wait.IGNORE_CONDITION)
        if eventPlayer.isAlive():
            eventPlayer.setHealth(eventPlayer.getMaxHealth())
        eventPlayer.setUltCharge(0)
        Boss_Ult_Ready_At = getTotalTimeElapsed() + BOSS_ULT_INITIAL_DELAY
        if bossRole(Boss_Hero) == BOSS_ROLE_DAMAGE and Boss_Damage_Modification_Id == null:
            startDamageModification(getPlayers(Team.2), getPlayers(Team.1), 100 + BOSS_DAMAGE_BONUS_PERCENT, DamageReeval.RECEIVERS_AND_DAMAGERS)
            Boss_Damage_Modification_Id = getLastDamageModification()
        if Debug_Enabled:
            enableInspector()
            logToInspector("[BOSS] 第 {0} 波 首只僵尸晋升 BOSS: 英雄 {1} 职责 {2}".format(zombieCurrentWave(), eventPlayer.getHero(), bossRole(Boss_Hero)))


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
    @Condition eventPlayer.getHero() != Hero.ECHO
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


# ========== 全池通用 BOSS 攻击模式: 覆盖普通僵尸英雄池其余 34 个英雄, 首只僵尸晋升任何英雄都有对应打法 ==========

# 近战重装(莱因哈特/布丽吉塔/温斯顿/托比昂): 贴近挥锤/电枪/链枷, 按冷却冲锋、盾击/飞锤、跳包、护盾与超载。
rule "Boss - Melee bruiser pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.REINHARDT, Hero.BRIGITTE, Hero.WINSTON, Hero.TORBJORN]

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            if eventPlayer.getHero() == Hero.REINHARDT and bossDistance() > 5 and bossDistance() <= 18 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
            elif eventPlayer.getHero() == Hero.BRIGITTE:
                if bossDistance() <= 16 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
                elif bossDistance() <= 8 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
            elif eventPlayer.getHero() == Hero.WINSTON:
                if bossDistance() <= 8 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
                elif bossDistance() > 8 and bossDistance() <= 25 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
            elif eventPlayer.getHero() == Hero.TORBJORN and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
            if bossDistance() <= bossPrimaryRange(eventPlayer.getHero()):
                eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        wait(0.3, Wait.ABORT_WHEN_FALSE)


# 重装火力(D.VA/毛加/奥丽莎/西格玛/查莉娅/路霸): 主武器压制, 微导弹/心脏过载/标枪/石头/护盾/钩子按机制释放; 路霸半血呼吸回血。
rule "Boss - Heavy gunner pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.DVA, Hero.MAUGA, Hero.ORISA, Hero.SIGMA, Hero.ZARYA, Hero.ROADHOG]

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            if eventPlayer.getHero() == Hero.DVA:
                if bossDistance() <= 22 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getHero() == Hero.MAUGA:
                if bossDistance() <= 16 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
                elif bossDistance() > 10 and bossDistance() <= 25 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
            elif eventPlayer.getHero() == Hero.ORISA:
                if bossDistance() <= 18 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
                if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and (eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.75 or bossDistance() <= 10):
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
            elif eventPlayer.getHero() == Hero.SIGMA:
                if bossDistance() <= 20 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getHero() == Hero.ZARYA:
                if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and (eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.75 or bossDistance() <= 12):
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
            elif eventPlayer.getHero() == Hero.ROADHOG:
                if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.5 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
                    wait(2, Wait.ABORT_WHEN_FALSE)
                elif bossDistance() > 5 and bossDistance() <= 18 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
                    wait(0.8, Wait.ABORT_WHEN_FALSE)
            if bossDistance() <= bossPrimaryRange(eventPlayer.getHero()) and (eventPlayer.getHero() != Hero.ORISA or not eventPlayer.isUsingAbility2()):
                eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        wait(0.3, Wait.ABORT_WHEN_FALSE)


# 末日铁拳: 右键火箭重拳按住蓄力再松开冲拳, 技能1裂地重拳跃击近身, 低血技能2悍猛格挡, 间隙左手炮补伤害。
rule "Boss - Doomfist pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.DOOMFIST

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget() and not eventPlayer.isUsingUltimate():
            if eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0 and bossDistance() <= 18 and not eventPlayer.isUsingAbility1() and not eventPlayer.isUsingAbility2():
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
                wait(random.uniform(0.5, 1.1), Wait.IGNORE_CONDITION)
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                wait(0.6, Wait.ABORT_WHEN_FALSE)
            elif bossDistance() <= 12 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1():
                eventPlayer.forceButtonPress(Button.ABILITY_1)
                wait(0.5, Wait.ABORT_WHEN_FALSE)
            elif eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.55 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
                eventPlayer.forceButtonPress(Button.ABILITY_2)
            if bossDistance() <= 11 and not eventPlayer.isUsingAbility1() and not eventPlayer.isUsingAbility2():
                eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
        wait(0.25, Wait.ABORT_WHEN_FALSE)


# 突进近战(骇灾/探奇): 骇灾技能1狂跃扑向后补按一次劈砍+尖刺墙; 探奇技能1钻地接近后按主武器钻出爆发、右键钻头突刺。
rule "Boss - Diver pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.HAZARD, Hero.VENTURE]

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            if eventPlayer.getHero() == Hero.HAZARD:
                if bossDistance() > 8 and bossDistance() <= 22 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1():
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
                    wait(0.55, Wait.IGNORE_CONDITION)
                    if eventPlayer.isAlive() and bossHasTarget():
                        eventPlayer.forceButtonPress(Button.ABILITY_1)
                    wait(0.5, Wait.ABORT_WHEN_FALSE)
                elif bossDistance() <= 18 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
            else:
                if bossDistance() <= 12 and eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0:
                    eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
                elif bossDistance() > 8 and bossDistance() <= 20 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
                    wait(1.5, Wait.IGNORE_CONDITION)
                    eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
                    wait(0.6, Wait.ABORT_WHEN_FALSE)
            if bossDistance() <= bossPrimaryRange(eventPlayer.getHero()):
                eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        wait(0.3, Wait.ABORT_WHEN_FALSE)


# 突袭输出(死神/源氏/猎空/黑影): 死神霰弹近射+残血幽灵形态回血自保, 源氏飞镖+影+格挡, 猎空双枪+闪现+回溯, 黑影手枪扫射+技能1侵染炸弹。
rule "Boss - Flanker pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.REAPER, Hero.GENJI, Hero.TRACER, Hero.SOMBRA]

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            if eventPlayer.getHero() == Hero.REAPER:
                if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.45 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1():
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
                    wait(1.8, Wait.IGNORE_CONDITION)
                    eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
                if bossDistance() <= bossPrimaryRange(eventPlayer.getHero()) and not eventPlayer.isUsingAbility1():
                    eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
                else:
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            elif eventPlayer.getHero() == Hero.GENJI:
                if bossDistance() <= 14 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
                if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.65 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
                if bossDistance() <= bossPrimaryRange(eventPlayer.getHero()):
                    eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
                else:
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            elif eventPlayer.getHero() == Hero.TRACER:
                if bossDistance() > 8 and eventPlayer.getAbilityCharge(Button.ABILITY_1) > 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
                    wait(0.9, Wait.ABORT_WHEN_FALSE)
                if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.45 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
                if bossDistance() <= bossPrimaryRange(eventPlayer.getHero()):
                    eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
                else:
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            else:
                if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
                if bossDistance() <= bossPrimaryRange(eventPlayer.getHero()):
                    eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
                else:
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        wait(0.3, Wait.ABORT_WHEN_FALSE)


# 远程输出(76/索杰恩/卡西迪/艾什/堡垒/半藏/黑百合/回声/弗蕾娅/法老之鹰): 主武器持续射击或节奏点射/拉弓, 配各自直射/范围技能。
rule "Boss - Ranged dps pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.SOLDIER, Hero.SOJOURN, Hero.CASSIDY, Hero.ASHE, Hero.BASTION, Hero.HANZO, Hero.WIDOWMAKER, Hero.ECHO, Hero.FREJA, Hero.PHARAH]

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            if eventPlayer.getHero() == Hero.SOLDIER:
                if bossDistance() >= 6 and bossDistance() <= 26 and eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0:
                    eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
                if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.65 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getHero() == Hero.SOJOURN:
                if bossDistance() <= 24 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getHero() == Hero.CASSIDY:
                if bossDistance() <= 12 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getHero() == Hero.ASHE:
                if bossDistance() <= 25 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getHero() == Hero.BASTION:
                if bossDistance() <= 22 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1():
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
                    wait(0.5, Wait.ABORT_WHEN_FALSE)
                elif bossDistance() >= 10 and bossDistance() <= 22 and eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0:
                    eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
            elif eventPlayer.getHero() == Hero.WIDOWMAKER:
                if bossDistance() <= 20 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getHero() == Hero.ECHO:
                if bossDistance() <= 15 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
                    wait(1.8, Wait.ABORT_WHEN_FALSE)
                elif bossDistance() <= 20 and eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0 and not eventPlayer.isUsingAbility2():
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                    eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
                    wait(0.6, Wait.ABORT_WHEN_FALSE)
            if eventPlayer.getHero() == Hero.HANZO:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                if bossDistance() <= bossPrimaryRange(eventPlayer.getHero()):
                    eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
                    wait(0.6, Wait.ABORT_WHEN_FALSE)
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            elif eventPlayer.getHero() in [Hero.CASSIDY, Hero.ASHE]:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                if bossDistance() <= bossPrimaryRange(eventPlayer.getHero()):
                    eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
            elif bossDistance() <= bossPrimaryRange(eventPlayer.getHero()) and (eventPlayer.getHero() != Hero.ECHO or not eventPlayer.isUsingAbility2()):
                eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        wait(0.35, Wait.ABORT_WHEN_FALSE)


# 支援型(安娜/巴蒂斯特/伊拉瑞/朱诺/禅雅塔/莫伊拉/天使): 输出同时保留各自招牌技能(睡针禁疗雷/维生力场/光塔/超能环/乱/黑球/手枪)。
rule "Boss - Support kit pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.ANA, Hero.BAPTISTE, Hero.ILLARI, Hero.JUNO, Hero.ZENYATTA, Hero.MOIRA, Hero.MERCY]

    while true:
        eventPlayer.Boss_Target_Player = getClosestPlayer(eventPlayer, Team.2)
        eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
        if bossHasTarget():
            if eventPlayer.getHero() == Hero.ANA:
                if bossDistance() <= 16 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
                    wait(0.6, Wait.ABORT_WHEN_FALSE)
                if bossDistance() <= 18 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getHero() == Hero.BAPTISTE:
                if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.85 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
                if (eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.7 or bossDistance() <= 10) and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getHero() == Hero.ILLARI:
                if bossDistance() <= 7 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
                if bossDistance() <= 20 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getHero() == Hero.JUNO:
                if bossDistance() <= 18 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getHero() == Hero.ZENYATTA:
                if bossDistance() <= 24 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
                    wait(0.8, Wait.ABORT_WHEN_FALSE)
            elif eventPlayer.getHero() == Hero.MOIRA:
                if bossDistance() <= 20 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                    eventPlayer.forceButtonPress(Button.ABILITY_2)
                    wait(0.2, Wait.IGNORE_CONDITION)
                    eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
                    wait(0.8, Wait.ABORT_WHEN_FALSE)
            if eventPlayer.getHero() == Hero.ILLARI:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                if bossDistance() <= bossPrimaryRange(eventPlayer.getHero()):
                    eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
                    wait(0.5, Wait.IGNORE_CONDITION)
                    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            elif bossDistance() <= bossPrimaryRange(eventPlayer.getHero()):
                eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        wait(0.3, Wait.ABORT_WHEN_FALSE)
