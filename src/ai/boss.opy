#!mainFile "../main.opy"

# 属性强化波次起(第 8 波)每波一只小 BOSS:
# - 不额外 createDummy 抢英雄模型名额: 每波直接把本波第一只已刷出的普通僵尸晋升为 BOSS;
# - 与普通僵尸共用配额: BOSS 在场时普通僵尸补到配额减 1, 总压力不变, BOSS 阵亡后不重复晋升并补回普通僵尸;
# - 晋升时仅对该 BOSS 玩家放开武器/技能/大招开关, 按真实职责给普通僵尸提供坦克护甲/增伤/回血光环;
# - 只找最近玩家交战和拖延, 不向脑子推进; 主辅武器/技能/大招按英雄逐个放行或关闭;
# - 技能与大招走各英雄的条件触发规则, 生命为本波普通僵尸缩放后的 16 倍; 受伤随已损失生命获得最高 80% 减伤。
# - 备战阶段禁止击退并以出生点为锚点防消散; 进攻开始恢复击退接收。

# Boss_Target_Player / Boss_Target_Distance 由 Boss - Refresh target 每 0.2 秒刷新, 分支里直接读缓存不重复算距离。
# 条件触发规则在条件持续为真时只执行一次: 周期性规则用时间戳门控, 执行后写回下次时间主动切假再切真。


# 每波第一只普通僵尸入场即被钦定为 BOSS: 先原子占位设置 Is_Boss/Boss_Player 再改开关, 其它实例不会再重复晋升。
# 不再额外 createDummy, BOSS 复用首只僵尸已加载的英雄模型, 不受独特英雄皮肤组合上限影响, 也不会与后续普通僵尸同质化。
rule "Boss - Promote first zombie":
    @Event eachPlayer
    @Team 1
    @Condition isGameInProgress()
    @Condition eventPlayer.isDummy()
    @Condition not eventPlayer.Is_Boss
    @Condition (Current_Wave if Is_Attack_Phase else Current_Wave + 1) >= BOSS_START_WAVE
    @Condition Boss_Player == null
    @Condition Boss_Spawned_Wave != (Current_Wave if Is_Attack_Phase else Current_Wave + 1)
    @Condition not isAssemblingHeroes()
    @Condition not Is_Attack_Phase or Wave_Attack_Time_Left > 10

    Boss_Player = eventPlayer
    Boss_Spawned_Wave = Current_Wave if Is_Attack_Phase else Current_Wave + 1
    Boss_Hero = eventPlayer.getHero()
    eventPlayer.Is_Boss = true
    eventPlayer.Boss_Anchored = false
    eventPlayer.Boss_Target_Player = sorted(getLivingPlayers(Team.2), lambda player: distance(eventPlayer, player))[0] if getNumberOfLivingPlayers(Team.2) > 0 else null
    eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    eventPlayer.stopForcingButton(Button.ABILITY_1)
    eventPlayer.setPrimaryFireEnabled(true)
    eventPlayer.setSecondaryFireEnabled(true)
    eventPlayer.setAbility1Enabled(true)
    eventPlayer.setAbility2Enabled(true)
    # 托比昂的炮台会被引擎内置 AI 反复拖去抡锤修理, BOSS 会丢下玩家跑去敲炮台, 直接禁用。
    if eventPlayer.getHero() == Hero.TORBJORN:
        eventPlayer.setAbility2Enabled(false)
    eventPlayer.setUltEnabled(true)
    eventPlayer.disableRespawn()
    if not Is_Attack_Phase:
        eventPlayer.Boss_Prep_Anchor = eventPlayer.getPosition()
        eventPlayer.setKnockbackReceived(0)
        eventPlayer.setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
    else:
        eventPlayer.Boss_Prep_Anchor = null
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
        # 满血基准 100%, 由 Boss - Dynamic mitigation 按已损失生命下调。
        eventPlayer.setDamageReceived(100)
        if Boss_Hero in BOSS_TANK_HEROES or Boss_Hero in BOSS_SUPPORT_HEROES:
            eventPlayer.setDamageDealt(100 + BOSS_DAMAGE_BONUS_PERCENT)
        wait(0.016, Wait.IGNORE_CONDITION)
        if eventPlayer.isAlive():
            eventPlayer.setHealth(eventPlayer.getMaxHealth())
            # 每秒回复自身最大生命 4%, 阵亡时由 Boss - Defeated 停止, 无需循环。
            eventPlayer.startHealingOverTime(eventPlayer, 999999986991104, eventPlayer.getMaxHealth() * BOSS_REGEN_PERCENT / 100)
            eventPlayer.Boss_Regen_HoT_Id = getLastHealingOverTimeId()
        eventPlayer.setUltCharge(0)
        Boss_Support_Regen_At = getTotalTimeElapsed()
        Boss_Lucio_Crossfade_At = getTotalTimeElapsed() + 3
        if Boss_Hero not in BOSS_TANK_HEROES and Boss_Hero not in BOSS_SUPPORT_HEROES and Boss_Damage_Modification_Id == null:
            startDamageModification(getPlayers(Team.2), getPlayers(Team.1), 100 + BOSS_DAMAGE_BONUS_PERCENT, DamageReeval.RECEIVERS_AND_DAMAGERS)
            Boss_Damage_Modification_Id = getLastDamageModification()
        if Debug_Enabled:
            enableInspector()
            logToInspector(
                "[BOSS] 第 {0} 波 首只僵尸晋升 BOSS: 英雄 {1} 职责 {2}".format(
                    Current_Wave if Is_Attack_Phase else Current_Wave + 1,
                    eventPlayer.getHero(),
                    BOSS_ROLE_TANK if Boss_Hero in BOSS_TANK_HEROES else BOSS_ROLE_SUPPORT if Boss_Hero in BOSS_SUPPORT_HEROES else BOSS_ROLE_DAMAGE
                )
            )


# 已损失生命越多减伤越高: 受伤百分比 = 100 - 80 * (1 - 当前生命/最大生命); 自疗会抬高生命, 所以每秒刷新。
rule "Boss - Dynamic mitigation":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition isGameInProgress()

    wait(1, Wait.ABORT_WHEN_FALSE)
    eventPlayer.setDamageReceived(100 - BOSS_MITIGATION_MAX_PERCENT * (1 - eventPlayer.getHealth() / eventPlayer.getMaxHealth()))
    if ruleCondition:
        loop()


# 备战阶段被推离出生点或出界消散时拉回锚点; 进攻阶段不生效, 正常吃击退。
rule "Boss - Prep anchor guard":
    @Condition isGameInProgress()
    @Condition not Is_Attack_Phase
    @Condition Boss_Player != null
    @Condition Boss_Player.isAlive()
    @Condition Boss_Player.Boss_Prep_Anchor != null
    @Condition distance(Boss_Player.getPosition(), Boss_Player.Boss_Prep_Anchor) > 1.5 or Boss_Player.hasStatus(Status.PHASED_OUT)

    Boss_Player.teleport(Boss_Player.Boss_Prep_Anchor)


rule "Boss - Defeated":
    @Event playerDied
    @Team 1
    @Condition eventPlayer.Is_Boss

    if eventPlayer.Boss_Regen_HoT_Id != null:
        stopHealingOverTime(eventPlayer.Boss_Regen_HoT_Id)
        eventPlayer.Boss_Regen_HoT_Id = null
    # 地形致死(含击退坠崖)一律复活, 玩家伤害击杀才不复活: 保留 Is_Boss 与 Boss_Player, 不调用 bossClearActive()。
    if eventWasEnvironment:
        Boss_Revive_Until = getTotalTimeElapsed() + BOSS_TERRAIN_REVIVE_DELAY + 1
        if Debug_Enabled:
            logToInspector("[BOSS] 地形杀阵亡, {0} 秒后复活".format(BOSS_TERRAIN_REVIVE_DELAY))
        wait(BOSS_TERRAIN_REVIVE_DELAY, Wait.IGNORE_CONDITION)
        # respawn 出生由 [Mode]: Spawn Teleport 传到僵尸出生点, Boss - Initialize 在 isAlive 恢复后自动重设属性与回血 HoT;
        # 若波次清场已把 Boss_Player 置空则不复活。
        if isGameInProgress() and Is_Attack_Phase and Boss_Player == eventPlayer and not eventPlayer.isAlive():
            eventPlayer.respawn()
    else:
        bossClearActive()
        if Boss_Hero in BOSS_TANK_HEROES:
            Player_List = getPlayers(Team.1).filter(lambda player: not player.Is_Boss and player.Boss_Armor_Pool != null)
            for Loop_Index in range(len(Player_List)):
                if Player_List[Loop_Index].isAlive():
                    removeHealthPool(Player_List[Loop_Index].Boss_Armor_Pool)
                Player_List[Loop_Index].Boss_Armor_Pool = null


# BOSS 机器人被引擎卡掉/回收时不会触发 playerDied, 清理残留的 Boss_Player 与增伤修改器, 让波次按无 BOSS 正常结束。
# 地形杀等待 respawn 期间假人 hasSpawned() 也是 false, 由 Boss_Revive_Until 保护避免误清。
rule "Boss - Reconcile missing boss":
    @Condition isGameInProgress()
    @Condition Boss_Player != null
    @Condition not Boss_Player.hasSpawned()
    @Condition getTotalTimeElapsed() >= Boss_Revive_Until

    bossClearActive()


# 所有 BOSS 统一的大招规则: 随机等 4~5 秒错开并节流, 充能与释放在同一条规则里避免补能竞态; 按住跨多帧防后摇吞键。
rule "Boss - Use Ultimate":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() not in BOSS_NO_ULT_HEROES
    @Condition not eventPlayer.isUsingUltimate()
    @Condition eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive()
    @Condition eventPlayer.Boss_Target_Distance <= (
        20 if eventPlayer.getHero() == Hero.WIDOWMAKER
        else 18 if eventPlayer.getHero() == Hero.MEI
        else 15 if eventPlayer.getHero() == Hero.KIRIKO
        else 14 if eventPlayer.getHero() in [Hero.JUNKER_QUEEN, Hero.JUNO, Hero.ILLARI, Hero.MERCY, Hero.CASSIDY, Hero.ASHE, Hero.HANZO, Hero.FREJA, Hero.DOOMFIST]
        else 13 if eventPlayer.getHero() == Hero.ZARYA
        else 12 if eventPlayer.getHero() in [Hero.ANA, Hero.BAPTISTE, Hero.SOMBRA, Hero.SIGMA, Hero.GENJI]
        else 9 if eventPlayer.getHero() in [Hero.RAMATTRA, Hero.REAPER, Hero.ORISA]
        else 10
    )

    wait(random.uniform(4, 5), Wait.IGNORE_CONDITION)
    if (
        eventPlayer.isAlive()
        and Is_Attack_Phase
        and not eventPlayer.isUsingUltimate()
        and eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive()
        and eventPlayer.Boss_Target_Distance <= (
            20 if eventPlayer.getHero() == Hero.WIDOWMAKER
            else 18 if eventPlayer.getHero() == Hero.MEI
            else 15 if eventPlayer.getHero() == Hero.KIRIKO
            else 14 if eventPlayer.getHero() in [Hero.JUNKER_QUEEN, Hero.JUNO, Hero.ILLARI, Hero.MERCY, Hero.CASSIDY, Hero.ASHE, Hero.HANZO, Hero.FREJA, Hero.DOOMFIST]
            else 13 if eventPlayer.getHero() == Hero.ZARYA
            else 12 if eventPlayer.getHero() in [Hero.ANA, Hero.BAPTISTE, Hero.SOMBRA, Hero.SIGMA, Hero.GENJI]
            else 9 if eventPlayer.getHero() in [Hero.RAMATTRA, Hero.REAPER, Hero.ORISA]
            else 10
        )
    ):
        eventPlayer.setUltCharge(100)
        wait(0.1, Wait.IGNORE_CONDITION)
        eventPlayer.startForcingButton(Button.ULTIMATE)
        wait(0.3, Wait.IGNORE_CONDITION)
        eventPlayer.stopForcingButton(Button.ULTIMATE)
        waitUntil(eventPlayer.getUltCharge() < 100, 1.5)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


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
    @Condition Boss_Hero in BOSS_TANK_HEROES
    @Condition eventPlayer.Boss_Armor_Pool == null

    eventPlayer.addHealthPool(Health.ARMOR, ceil(eventPlayer.getMaxHealth() * BOSS_TANK_ARMOR_PERCENT / 100), true, false)
    eventPlayer.Boss_Armor_Pool = getLastCreatedHealthPool()


rule "Boss - Reset armor pool on zombie death":
    @Event playerDied
    @Team 1
    @Condition not eventPlayer.Is_Boss
    @Condition eventPlayer.Boss_Armor_Pool != null

    eventPlayer.Boss_Armor_Pool = null


# 辅助职责: 普通僵尸每秒回复最大生命 2%(时间戳节流, 条件触发不轮询)。
rule "Boss - Support regeneration":
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition Boss_Player != null
    @Condition Boss_Player.isAlive()
    @Condition Boss_Hero in BOSS_SUPPORT_HEROES
    @Condition getTotalTimeElapsed() - Boss_Support_Regen_At >= 1

    Boss_Support_Regen_At = getTotalTimeElapsed()
    Player_List = getLivingPlayers(Team.1).filter(lambda player: not player.Is_Boss)
    for Loop_Index in range(len(Player_List)):
        heal(Player_List[Loop_Index], Boss_Player, Player_List[Loop_Index].getMaxHealth() * BOSS_SUPPORT_REGEN_PERCENT / 100)


# 统一刷新目标缓存与转向; 治疗型英雄不自动转向玩家, 但仍刷新目标缓存供各自技能使用。
rule "Boss - Refresh target":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Target_Next_At

    eventPlayer.Boss_Target_Next_At = getTotalTimeElapsed() + 0.2
    eventPlayer.Boss_Target_Player = sorted(getLivingPlayers(Team.2), lambda player: distance(eventPlayer, player))[0] if getNumberOfLivingPlayers(Team.2) > 0 else null
    eventPlayer.Boss_Target_Distance = distance(eventPlayer, eventPlayer.Boss_Target_Player) if eventPlayer.Boss_Target_Player != null else 999999
    if (eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive()) and eventPlayer.getHero() not in [Hero.KIRIKO, Hero.MOIRA, Hero.MERCY, Hero.ZENYATTA]:
        eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition() - vect(0, 0.3, 0)), 360)


# 拉玛刹(坦克): 天罚形态与法杖主武器常按; 右键虚空屏障、E 吞噬漩涡、技能1天罚变身按条件触发。
rule "Boss - Ramattra pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.RAMATTRA
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        if eventPlayer.isUsingAbility1() or not eventPlayer.isUsingAbility2():
            eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        if not eventPlayer.isUsingAbility1() and eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0 and not eventPlayer.isUsingAbility2():
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
        if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
            eventPlayer.forceButtonPress(Button.ABILITY_2)
        if not eventPlayer.isUsingAbility1() and not eventPlayer.isUsingUltimate() and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.forceButtonPress(Button.ABILITY_1)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.3


# 渣客女王(坦克): 主武器常按、战吼按冷却; E 斧击保留 5m 最大距离限制。
rule "Boss - Junker Queen pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.JUNKER_QUEEN
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        if eventPlayer.Boss_Target_Distance <= 5 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.forceButtonPress(Button.ABILITY_2)
        if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_1)
        eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.3


# 哈德逊(输出): 挡雨伞持续时间由统一持续时间设置延长, 右键撑伞随机等待一段时间再收伞, E 大摆拳按冷却击退。
rule "Boss - Hudson pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.HUDSON
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
            eventPlayer.forceButtonPress(Button.ABILITY_2)
            wait(0.9, Wait.ABORT_WHEN_FALSE)
        if eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0:
            eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
            wait(random.uniform(2, 5), Wait.IGNORE_CONDITION)
            eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
            wait(0.5, Wait.ABORT_WHEN_FALSE)
        eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.25


# 秩序之光(输出): 贴近后左键近战光束常按, 有充能时按技能1放哨戒炮; 大招光子屏障走统一大招规则。
rule "Boss - Symmetra pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.SYMMETRA
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        if eventPlayer.getAbilityCharge(Button.ABILITY_1) > 0:
            eventPlayer.forceButtonPress(Button.ABILITY_1)
            wait(2, Wait.ABORT_WHEN_FALSE)
        eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.3


# 美(输出): 全部攻击方式开放 —— 冰霜喷雾(≤10m 主武器)、冰锥点射(>10m 副武器)、急冻(ABILITY_1)与冰墙(ABILITY_2)。
rule "Boss - Mei pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.MEI
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.45 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1():
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
            eventPlayer.forceButtonPress(Button.ABILITY_1)
            wait(4.2, Wait.ABORT_WHEN_FALSE)
        elif eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
            eventPlayer.forceButtonPress(Button.ABILITY_2)
            wait(0.3, Wait.ABORT_WHEN_FALSE)
            eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
            wait(0.9, Wait.ABORT_WHEN_FALSE)
        elif eventPlayer.Boss_Target_Distance <= 10:
            eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
            eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
            wait(0.85, Wait.ABORT_WHEN_FALSE)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.3


# 雾子(辅助): 瞬步(技能1)冷却好了有队友就飞过去, 铃铛保护周围僵尸, 治疗御札奶队友; 主武器是御札、副武器是苦无, 不按苦无键所以不用武器攻击玩家。
rule "Boss - Kiriko pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.KIRIKO
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    Player_List = getLivingPlayers(Team.1).filter(
        lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= 25 and player.getHealth() <= player.getMaxHealth() * 92
    )
    Player_List = sorted(Player_List, lambda player: player.getHealth() / player.getMaxHealth())
    if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and len(getLivingPlayers(Team.1).filter(lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= 30)) > 0:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        Player_List = sorted(getLivingPlayers(Team.1).filter(lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= 30), lambda player: player.getHealth() / player.getMaxHealth())
        eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), Player_List[0].getEyePosition()), 360)
        wait(0.25, Wait.ABORT_WHEN_FALSE)
        eventPlayer.forceButtonPress(Button.ABILITY_1)
        wait(0.6, Wait.ABORT_WHEN_FALSE)
    elif (
        eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
        and (
            len(getLivingPlayers(Team.1).filter(lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= 12 and player.getHealth() <= player.getMaxHealth() * 80)) > 0
            or eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.8
            or eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive()
        )
    ):
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        if len(Player_List) > 0:
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), Player_List[0].getEyePosition()), 360)
        elif eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition()), 360)
        wait(0.3, Wait.ABORT_WHEN_FALSE)
        eventPlayer.forceButtonPress(Button.ABILITY_2)
    elif len(Player_List) > 0:
        # 治疗御札按面朝方向窄锥锁定队友, 先转向血量比例最低的队友再引导。
        eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), Player_List[0].getEyePosition()), 360)
        wait(0.35, Wait.ABORT_WHEN_FALSE)
        eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
        wait(0.7, Wait.ABORT_WHEN_FALSE)
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition()), 360)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.3


# 卢西奥(辅助): 强音按冷却释放; 切歌由独立规则按随机间隔来回切换。
rule "Boss - Lucio pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.LUCIO
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    if (eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive()) and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
        eventPlayer.forceButtonPress(Button.ABILITY_2)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.5


# 卢西奥切歌(技能1 Crossfade): 每隔随机几秒按一次, 在治疗歌与加速歌之间来回切换(时间戳节流)。
rule "Boss - Lucio crossfade":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.LUCIO
    @Condition getTotalTimeElapsed() >= Boss_Lucio_Crossfade_At
    @Condition not eventPlayer.isUsingUltimate()

    Boss_Lucio_Crossfade_At = getTotalTimeElapsed() + random.uniform(3, 7)
    eventPlayer.forceButtonPress(Button.ABILITY_1)


# ========== 分英雄/分组 BOSS 攻击模式: 每个分支显式决定是否按主辅攻击键, 不用统一武器距离宏 ==========

# 近战重装(莱因哈特/布丽吉塔/温斯顿/托比昂): 贴近用武器攻击; 布丽吉塔流星飞锤在 Shift(ABILITY_1)、恢复包在 E(ABILITY_2)。
# 托比昂不放炮台(晋升时已禁用 E): 引擎内置 AI 会拖着 BOSS 去修炮台, 只保留铆钉枪主武器打玩家。
rule "Boss - Melee bruiser pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.REINHARDT, Hero.BRIGITTE, Hero.WINSTON, Hero.TORBJORN]
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
        if eventPlayer.getHero() == Hero.REINHARDT and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_1)
        elif eventPlayer.getHero() == Hero.BRIGITTE:
            if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
            elif (
                len(getLivingPlayers(Team.1).filter(lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= 15 and player.getHealth() <= player.getMaxHealth() * 85)) > 0
                and eventPlayer.getAbilityCharge(Button.ABILITY_2) > 0
            ):
                eventPlayer.forceButtonPress(Button.ABILITY_2)
                wait(0.5, Wait.ABORT_WHEN_FALSE)
        elif eventPlayer.getHero() == Hero.WINSTON:
            if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
        eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.3


# 重装火力(毛加/查莉娅): 保留近中距主武器压制与自身减伤技能。
rule "Boss - Heavy gunner pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.MAUGA, Hero.ZARYA]
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        if eventPlayer.getHero() == Hero.MAUGA:
            if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
        elif eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.75:
            eventPlayer.forceButtonPress(Button.ABILITY_1)
        eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.3


# 奥丽莎: 不按主辅攻击(不左键射击也不右键投能量标枪); 强固与标枪旋击按冷却持续触发, 大招撼地猛刺走统一大招规则。
rule "Boss - Orisa Fortify":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.ORISA
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0

    eventPlayer.forceButtonPress(Button.ABILITY_1)


rule "Boss - Orisa Javelin Spin":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.ORISA
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0

    eventPlayer.forceButtonPress(Button.ABILITY_2)


# 西格玛: 不用左键超能之球; 用技能1动能俘获、技能2质量吸附(投石)和大招引力乱流。
rule "Boss - Sigma pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.SIGMA
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    if (
        eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive()
        and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
        and not eventPlayer.isUsingAbility2()
    ):
        eventPlayer.forceButtonPress(Button.ABILITY_2)
    if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.85:
        eventPlayer.forceButtonPress(Button.ABILITY_1)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.4


# D.VA: 不开左键机炮也不自毁(自毁已列入不自动开大); 矩阵资源与持续时间完全由游戏设置(500% 充能/时长)管理, 有目标持续按住右键。
rule "Boss - Dva pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.DVA
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_1)
        eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
    else:
        eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.4


# 路霸: 关掉主辅(不按左键爆裂枪也不按右键废品压缩器高伤弹), 只用技能1链钩和技能2呼吸器; 大招鸡飞狗跳是持续远程扫射不自动开。
rule "Boss - Roadhog pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.ROADHOG
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.6 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_2)
        elif eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_1)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.35


# 末日铁拳: 全部放开 —— 左手炮、右键火箭重拳蓄力、技能1裂地重拳、技能2悍猛格挡; 大招毁天灭地跳起后补按左键确认落地位置。
rule "Boss - Doomfist pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.DOOMFIST
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    if eventPlayer.isUsingUltimate():
        eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
        wait(0.9, Wait.IGNORE_CONDITION)
        if eventPlayer.isAlive():
            eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
        wait(1.2, Wait.ABORT_WHEN_FALSE)
    else:
        if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
            if eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0 and not eventPlayer.isUsingAbility1() and not eventPlayer.isUsingAbility2():
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
                wait(random.uniform(0.45, 0.85), Wait.IGNORE_CONDITION)
                eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
                wait(0.5, Wait.ABORT_WHEN_FALSE)
            elif eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1():
                eventPlayer.forceButtonPress(Button.ABILITY_1)
            elif eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.65 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
                eventPlayer.forceButtonPress(Button.ABILITY_2)
            if not eventPlayer.isUsingAbility1() and not eventPlayer.isUsingAbility2():
                eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.25


# 突进近战(骇灾/探奇): 骇灾技能1狂跃扑向后补按劈砍+尖刺墙; 探奇钻地突进, 近身用主武器。
rule "Boss - Diver pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.HAZARD, Hero.VENTURE]
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        if eventPlayer.getHero() == Hero.HAZARD:
            if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1():
                eventPlayer.forceButtonPress(Button.ABILITY_1)
                wait(0.55, Wait.IGNORE_CONDITION)
                if eventPlayer.isAlive():
                    eventPlayer.forceButtonPress(Button.ABILITY_1)
            elif eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
        else:
            if eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0:
                eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
            elif eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
                wait(1.5, Wait.IGNORE_CONDITION)
                eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
        eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.3


# 源氏: 平时不按主辅(不射飞镖); 用技能1影突进和技能2闪格挡; 拔刀大招期间按住左键挥刀, 并用影贴近目标。
rule "Boss - Genji pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.GENJI
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    if eventPlayer.isUsingUltimate():
        if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
            eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
        else:
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
            if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
            if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.65 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.3


# 黑影: 不开主辅(不左键手枪也不右键在线修复); 用技能1赛博空间(区域削弱敌人伤害/治疗)和技能2位移传动, 大招电磁脉冲开放。
rule "Boss - Sombra pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.SOMBRA
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_1)
        if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_2)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.4


# 突袭输出(死神/猎空): 近距离武器+闪现/回溯或幽灵形态自保。
rule "Boss - Flanker pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.REAPER, Hero.TRACER]
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        if eventPlayer.getHero() == Hero.REAPER:
            if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.45 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 and not eventPlayer.isUsingAbility1():
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
                eventPlayer.forceButtonPress(Button.ABILITY_1)
                wait(1.8, Wait.IGNORE_CONDITION)
            if not eventPlayer.isUsingAbility1():
                eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            else:
                eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        else:
            if eventPlayer.getAbilityCharge(Button.ABILITY_1) > 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
                wait(0.6, Wait.ABORT_WHEN_FALSE)
            if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.45 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
            eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.3


# 远程输出: 一律不按主辅攻击(PRIMARY_FIRE/SECONDARY_FIRE), 只放行不依赖主辅按键的独立技能; 大招按英雄逐个决定(见 BOSS_NO_ULT_HEROES 与统一大招规则的距离阈值); 半藏走独立规则。
rule "Boss - Ranged dps pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.SOLDIER, Hero.SOJOURN, Hero.CASSIDY, Hero.ASHE, Hero.BASTION, Hero.WIDOWMAKER, Hero.ECHO, Hero.FREJA, Hero.PHARAH]
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
        if eventPlayer.getHero() == Hero.SOLDIER:
            # 螺旋飞弹在右键已禁, 只用技能2生物力场自奶; 目镜大需左键射击故不自动开。
            if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.65 and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
        elif eventPlayer.getHero() == Hero.SOJOURN:
            # 干扰弹(ABILITY_2)独立伤害区域; 超频大需右键充能射击故不自动开。
            if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
        elif eventPlayer.getHero() == Hero.CASSIDY:
            if eventPlayer.isUsingUltimate():
                # 神射手读条后再次按 Q 开枪, 不需要按左键。
                wait(2.2, Wait.ABORT_WHEN_FALSE)
                if eventPlayer.isAlive() and eventPlayer.getUltCharge() < 100:
                    eventPlayer.forceButtonPress(Button.ULTIMATE)
                wait(0.6, Wait.ABORT_WHEN_FALSE)
            elif eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
            elif eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
        elif eventPlayer.getHero() == Hero.ASHE:
            # 延时雷管投出后自动爆炸, 短筒猎枪近身击退自保; 鲍勃大招自动冲锋射击。
            if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
            elif eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
        elif eventPlayer.getHero() == Hero.WIDOWMAKER:
            if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
        elif eventPlayer.getHero() == Hero.ECHO:
            # 聚焦光线按一次自动引导最多 2 秒, 等待引导结束不再按 E 提前取消。
            if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
                eventPlayer.forceButtonPress(Button.ABILITY_2)
                wait(2.2, Wait.ABORT_WHEN_FALSE)
        elif eventPlayer.getHero() == Hero.FREJA:
            if eventPlayer.getAbilityCharge(Button.ABILITY_1) > 0:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
                wait(0.6, Wait.ABORT_WHEN_FALSE)
        elif eventPlayer.getHero() == Hero.PHARAH:
            # 法老之鹰: 只放震荡冲击(E)近中距击退, 火箭弹幕扫射大招不自动开。
            if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
                eventPlayer.forceButtonPress(Button.ABILITY_2)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.35


# 支援型(安娜/巴蒂斯特/伊拉瑞/禅雅塔/莫伊拉/天使): 技能放开使用, 避免主武器直接打玩家 ——
# 左键只在莫伊拉/天使奶队友时朝向受伤队友按; 莫伊拉按 E+右键丢伤害球但不按右键伤害光束, 禅雅塔不按左右键佛珠。
rule "Boss - Support kit pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.ANA, Hero.BAPTISTE, Hero.ILLARI, Hero.ZENYATTA, Hero.MOIRA, Hero.MERCY]
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    if eventPlayer.getHero() == Hero.ANA:
        if (eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive()) and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_1)
        elif (eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive()) and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_2)
    elif eventPlayer.getHero() == Hero.BAPTISTE:
        Player_List = getLivingPlayers(Team.1).filter(
            lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= 12 and player.getHealth() <= player.getMaxHealth() * 85
        )
        if (
            eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0
            and (eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.85 or len(Player_List) > 0)
        ):
            eventPlayer.forceButtonPress(Button.ABILITY_1)
        if (
            eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
            and (
                eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.7
                or len(Player_List) >= 2
                or eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive()
            )
        ):
            eventPlayer.forceButtonPress(Button.ABILITY_2)
    elif eventPlayer.getHero() == Hero.ILLARI:
        if eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_1)
        if (
            eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
            and (
                len(getLivingPlayers(Team.1).filter(lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= 14 and player.getHealth() <= player.getMaxHealth() * 90)) > 0
                or eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.9
            )
        ):
            eventPlayer.forceButtonPress(Button.ABILITY_2)
    elif eventPlayer.getHero() == Hero.ZENYATTA:
        Player_List = getLivingPlayers(Team.1).filter(
            lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= 20 and player.getHealth() <= player.getMaxHealth() * 95
        )
        Player_List = sorted(Player_List, lambda player: player.getHealth() / player.getMaxHealth())
        if len(Player_List) > 0 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), Player_List[0].getEyePosition()), 360)
            wait(0.25, Wait.ABORT_WHEN_FALSE)
            eventPlayer.forceButtonPress(Button.ABILITY_1)
        if (eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive()) and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition()), 360)
            wait(0.25, Wait.ABORT_WHEN_FALSE)
            eventPlayer.forceButtonPress(Button.ABILITY_2)
    elif eventPlayer.getHero() == Hero.MOIRA:
        if (
            eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive()
            and not eventPlayer.isUsingAbility1() and not eventPlayer.isUsingAbility2()
            and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
        ):
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition()), 360)
            eventPlayer.forceButtonPress(Button.ABILITY_2)
            # 按 E 进入选球状态后技能2冷却/使用中条件会变假, 等待必须用 IGNORE_CONDITION 才能补按右键选伤害球。
            wait(0.2, Wait.IGNORE_CONDITION)
            eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
            wait(0.6, Wait.ABORT_WHEN_FALSE)
        Player_List = getLivingPlayers(Team.1).filter(
            lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= 15 and player.getHealth() <= player.getMaxHealth() * 95
        )
        Player_List = sorted(Player_List, lambda player: player.getHealth() / player.getMaxHealth())
        if len(Player_List) > 0:
            # 莫伊拉左键是治疗喷雾只奶队友, 先转向血量比例最低的队友再喷。
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), Player_List[0].getEyePosition()), 360)
            wait(0.2, Wait.ABORT_WHEN_FALSE)
            eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            wait(0.7, Wait.ABORT_WHEN_FALSE)
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        elif eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition()), 360)
        if eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.45 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_1)
    else:
        # 天使: E 重生附近有灵魂球的队友, Shift 守护天使飞向受伤队友, 左键天使之杖只奶队友, 不用手枪也不牵增伤线。
        if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and len(getPlayers(Team.1).filter(lambda player: not player.isAlive() and not player.Is_Boss and distance(player, eventPlayer) <= 5)) > 0:
            eventPlayer.forceButtonPress(Button.ABILITY_2)
            wait(2.1, Wait.ABORT_WHEN_FALSE)
        Player_List = getLivingPlayers(Team.1).filter(
            lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= 15 and player.getHealth() <= player.getMaxHealth() * 95
        )
        Player_List = sorted(Player_List, lambda player: player.getHealth() / player.getMaxHealth())
        if len(Player_List) > 0:
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), Player_List[0].getEyePosition()), 360)
            wait(0.2, Wait.ABORT_WHEN_FALSE)
            eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
            wait(0.8, Wait.ABORT_WHEN_FALSE)
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
        elif eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition()), 360)
        Player_List = getLivingPlayers(Team.1).filter(
            lambda player: not player.Is_Boss and player != eventPlayer and distance(player, eventPlayer) <= 25 and player.getHealth() <= player.getMaxHealth() * 90
        )
        if len(Player_List) > 0 and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            Player_List = sorted(Player_List, lambda player: player.getHealth() / player.getMaxHealth())
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), Player_List[0].getEyePosition()), 360)
            wait(0.2, Wait.ABORT_WHEN_FALSE)
            eventPlayer.forceButtonPress(Button.ABILITY_1)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.3


# 朱诺(辅助): 不按左键医疗冲击枪打玩家; 允许右键脉冲星飞雷(按一次锁定, 到上限自动发射)和技能2超能环域, 大招轨道射线开放。
rule "Boss - Juno pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.JUNO
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    # 锁定期间不能按右键(会手动取消), 也不能用其他技能打断, 所以按下一次后等满 1.4 秒让它自动发射。
    if (eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive()) and eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0:
        eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition()), 360)
        eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
        wait(1.4, Wait.IGNORE_CONDITION)
    elif eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
        eventPlayer.forceButtonPress(Button.ABILITY_2)
    eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.4


# 半藏: 岚(技能2风暴箭)开启后补 5 次左键把 5 支箭射出, 不按住左键以免继续射普通蓄力箭; 大招竜由统一大招规则开启, 这里补左键放出龙箭。
rule "Boss - Hanzo pattern":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() == Hero.HANZO
    @Condition getTotalTimeElapsed() >= eventPlayer.Boss_Pattern_Next_At

    if eventPlayer.isUsingUltimate():
        if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive():
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition()), 360)
        wait(0.4, Wait.ABORT_WHEN_FALSE)
        eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
        eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 2.5
    else:
        eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
        if eventPlayer.Boss_Target_Player != null and eventPlayer.Boss_Target_Player.isAlive() and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0 and not eventPlayer.isUsingAbility2():
            eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Boss_Target_Player.getEyePosition()), 360)
            eventPlayer.forceButtonPress(Button.ABILITY_2)
            wait(0.2, Wait.IGNORE_CONDITION)
            eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
            wait(0.25, Wait.IGNORE_CONDITION)
            eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
            wait(0.25, Wait.IGNORE_CONDITION)
            eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
            wait(0.25, Wait.IGNORE_CONDITION)
            eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
            wait(0.25, Wait.IGNORE_CONDITION)
            eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
            eventPlayer.Boss_Pattern_Next_At = getTotalTimeElapsed() + 0.5


# BOSS 近身补 V 键近战(Base Melee 排除了 Is_Boss): 只在目标贴近且未按住主辅键时挥击, 不打断已有武器/光束/蓄力输出, 也不改各英雄主辅开关。
# 近战伤害吃 BOSS 自身的伤害修正; 不叠普通僵尸的近战附伤(Zombie Melee Bonus Damage 仍只对非 BOSS 生效)。
rule "Boss - Quick Melee":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.Boss_Target_Player != null
    @Condition eventPlayer.Boss_Target_Player.isAlive()
    @Condition eventPlayer.Boss_Target_Distance <= 4
    @Condition not eventPlayer.isHoldingButton(Button.PRIMARY_FIRE)
    @Condition not eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
    @Condition not eventPlayer.isUsingUltimate()

    wait(random.uniform(0.1, 0.3), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.MELEE)
    wait(0.5, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()
