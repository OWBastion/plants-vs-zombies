#!mainFile "../main.opy"

rule "[ai]: Set Bot Name":
    @Event eachPlayer
    @Team 1

    if eventPlayer.getHero() == Hero.BRIGITTE:
        eventPlayer.startForcingName("摇旗僵尸")
    elif eventPlayer.getHero() == Hero.DVA:
        eventPlayer.startForcingName("机甲僵尸")
    elif eventPlayer.getHero() == Hero.JUNO:
        eventPlayer.startForcingName("蹦极僵尸")
    elif eventPlayer.getHero() == Hero.HAZARD:
        eventPlayer.startForcingName("尖刺僵尸")
    elif eventPlayer.getHero() == Hero.JUNKER_QUEEN:
        eventPlayer.startForcingName("女王僵尸")
    elif eventPlayer.getHero() == Hero.ORISA:
        eventPlayer.startForcingName("钢板僵尸")
    elif eventPlayer.getHero() == Hero.RAMATTRA:
        eventPlayer.startForcingName("铁桶僵尸")
    elif eventPlayer.getHero() == Hero.REINHARDT:
        eventPlayer.startForcingName("冲锋僵尸")
    elif eventPlayer.getHero() == Hero.ROADHOG:
        eventPlayer.startForcingName("猪肉僵尸")
    elif eventPlayer.getHero() == Hero.ZARYA:
        eventPlayer.startForcingName("泡泡僵尸")
    elif eventPlayer.getHero() == Hero.MAUGA:
        eventPlayer.startForcingName("冲锋僵尸")
    elif eventPlayer.getHero() == Hero.ASHE:
        eventPlayer.startForcingName("炸药僵尸")
    elif eventPlayer.getHero() == Hero.BASTION:
        eventPlayer.startForcingName("机械僵尸")
    elif eventPlayer.getHero() == Hero.CASSIDY:
        eventPlayer.startForcingName("翻滚僵尸")
    elif eventPlayer.getHero() == Hero.ECHO:
        eventPlayer.startForcingName("飞行僵尸")
    elif eventPlayer.getHero() == Hero.GENJI:
        eventPlayer.startForcingName("水果忍者")
    elif eventPlayer.getHero() == Hero.FREJA:
        eventPlayer.startForcingName("飞天僵尸")
    elif eventPlayer.getHero() == Hero.HANZO:
        eventPlayer.startForcingName("跳跳僵尸")
    elif eventPlayer.getHero() == Hero.PHARAH:
        eventPlayer.startForcingName("气球僵尸")
    elif eventPlayer.getHero() == Hero.SOLDIER:
        eventPlayer.startForcingName("跑步僵尸")
    elif eventPlayer.getHero() == Hero.SOJOURN:
        eventPlayer.startForcingName("滑铲僵尸")
    elif eventPlayer.getHero() == Hero.SOMBRA:
        eventPlayer.startForcingName("隐身僵尸")
    elif eventPlayer.getHero() == Hero.SYMMETRA:
        eventPlayer.startForcingName("摄像头僵尸")
    elif eventPlayer.getHero() == Hero.TORBJORN:
        eventPlayer.startForcingName("矮人僵尸")
    elif eventPlayer.getHero() == Hero.VENTURE:
        eventPlayer.startForcingName("矿工僵尸")
    elif eventPlayer.getHero() == Hero.LUCIO:
        eventPlayer.startForcingName("音乐僵尸")
    elif eventPlayer.getHero() == Hero.MOIRA:
        eventPlayer.startForcingName("生化僵尸")
    elif eventPlayer.getHero() == Hero.ZENYATTA:
        eventPlayer.startForcingName("出家僵尸")
    elif eventPlayer.getHero() == Hero.WIDOWMAKER:
        eventPlayer.startForcingName("抓钩僵尸")
    elif eventPlayer.getHero() == Hero.REAPER:
        eventPlayer.startForcingName("活神")
    elif eventPlayer.getHero() == Hero.DOOMFIST:
        eventPlayer.startForcingName("铁拳僵尸")
    elif eventPlayer.getHero() == Hero.WINSTON:
        eventPlayer.startForcingName("跳高僵尸")
    elif eventPlayer.getHero() == Hero.SIGMA:
        eventPlayer.startForcingName("欧美僵尸")
    elif eventPlayer.getHero() == Hero.TRACER:
        eventPlayer.startForcingName("闪现僵尸")
    elif eventPlayer.getHero() == Hero.ILLARI:
        eventPlayer.startForcingName("光塔僵尸")
    elif eventPlayer.getHero() == Hero.ANA:
        eventPlayer.startForcingName("老太僵尸")
    elif eventPlayer.getHero() == Hero.BAPTISTE:
        eventPlayer.startForcingName("弹跳僵尸")
    elif eventPlayer.getHero() == Hero.KIRIKO:
        eventPlayer.startForcingName("瞬移僵尸")
    elif eventPlayer.getHero() == Hero.MERCY:
        eventPlayer.startForcingName("气球摩西")
    elif eventPlayer.getHero() == Hero.HUDSON:
        eventPlayer.startForcingName("雨伞僵尸")
    elif eventPlayer.getHero() == Hero.MEI:
        eventPlayer.startForcingName("冰冰冰僵尸")


#!define AI_BRAIN_RUSH_HEROES [Hero.PHARAH, Hero.MERCY]
#!define AI_BRAIN_LAND_RADIUS 2
#!define aiHorizontalDistanceToBrain() distance(eventPlayer.getPosition(), vect(Brain_Positions[0].x, eventPlayer.getPosition().y, Brain_Positions[0].z))
#!define bossClosestLivingPlayer() (sorted(getLivingPlayers(Team.2), lambda player: distance(eventPlayer, player))[0] if getNumberOfLivingPlayers(Team.2) > 0 else null)

def refreshTarget():
    @Name "//AI Refresh Target"

    # 小 BOSS 只找最近玩家交战, 不向脑子推进, 也不受"必须比僵尸更靠近脑子"的限制。
    # 只取存活玩家, 避免尸体成为最近目标导致 bossHasTarget() 恒假、BOSS 停手发呆。
    if eventPlayer.Is_Boss:
        eventPlayer.Chase_Target_Player = bossClosestLivingPlayer()
        if eventPlayer.Chase_Target_Player != null and (not eventPlayer.Chase_Target_Player.isAlive() or not eventPlayer.Chase_Target_Player.hasSpawned()):
            eventPlayer.Chase_Target_Player = null
        return

    if eventPlayer.getHero() in AI_BRAIN_RUSH_HEROES:
        eventPlayer.Visible_Target_Candidates = []
        eventPlayer.Chase_Target_Player = null
        return

    eventPlayer.Visible_Target_Candidates = getLivingPlayers(getOppositeTeam(eventPlayer.getTeam())).filter(lambda player: player.hasSpawned())
    eventPlayer.Visible_Target_Candidates = eventPlayer.Visible_Target_Candidates.filter(lambda player: player.getPosition().y - eventPlayer.getPosition().y <= 5.5 and distance(player.getPosition(), Brain_Positions[0].getPosition()) < distance(eventPlayer.getPosition(), Brain_Positions[0].getPosition()))
    eventPlayer.Visible_Target_Candidates = eventPlayer.Visible_Target_Candidates.filter(lambda player: isInLoS(eventPlayer.getEyePosition(), player))
    if len(eventPlayer.Visible_Target_Candidates) > 0:
        eventPlayer.Chase_Target_Player = sorted(eventPlayer.Visible_Target_Candidates, lambda player: distance(eventPlayer, player))[0]
    else:
        eventPlayer.Chase_Target_Player = null


def AITarget():
    @Name "//AI Target"

    if eventPlayer.Chase_Target_Player == null or eventPlayer.Chase_Target_Player.isAlive() != true or eventPlayer.Chase_Target_Player.hasSpawned() != true or eventPlayer.Chase_Target_Player.getPosition().y - eventPlayer.getPosition().y > 5.5 or eventPlayer.Target_Refresh_Time == 6:
        eventPlayer.Target_Refresh_Time = 0
        refreshTarget()
        chaseAtRate(eventPlayer.Target_Refresh_Time, 6, 1)


#!define AI_THROTTLE 0.85
# 小 BOSS 的速度与停步距离按英雄职责在 vars.opy 中定义。
#!define aiThrottle() (bossThrottle(eventPlayer.getHero()) if eventPlayer.Is_Boss else AI_THROTTLE)

#!define ZOMBIE_MELEE_RANGE 3.5
#!define zombieInMeleeRange() (eventPlayer.Chase_Target_Player != null and eventPlayer.Chase_Target_Player.isAlive() and distance(eventPlayer, eventPlayer.Chase_Target_Player) <= ZOMBIE_MELEE_RANGE)

#!define ZOMBIE_MELEE_BONUS_FLAT 50
#!define ZOMBIE_MELEE_BONUS_MAX_HP_PERCENT 8
#!define zombieMeleeBonusDamage() (ZOMBIE_MELEE_BONUS_FLAT + victim.getMaxHealth() * ZOMBIE_MELEE_BONUS_MAX_HP_PERCENT / 100)

#!define ZOMBIE_WEAPON_MELEE_HEROES [Hero.REINHARDT, Hero.BRIGITTE, Hero.WINSTON]
# 温斯顿电枪射程远大于挥击距离, 锤子与连枷按武器实际距离取 5 米。
#!define zombieWeaponRange() (8 if eventPlayer.getHero() == Hero.WINSTON else 5)
#!define zombieWeaponInRange() (eventPlayer.Chase_Target_Player != null and eventPlayer.Chase_Target_Player.isAlive() and distance(eventPlayer, eventPlayer.Chase_Target_Player) <= zombieWeaponRange())


def AIMove():
    @Name "//AI Move"

    # 小 BOSS 只与玩家交战: 有目标时按英雄停步距离推进/站桩, 没有目标时原地等待而不是走向脑子。
    if eventPlayer.Is_Boss:
        if eventPlayer.Chase_Target_Player == null or eventPlayer.Chase_Target_Player.isAlive() != true or eventPlayer.Boss_Anchored:
            eventPlayer.stopForcingThrottle()
            return
        if eventPlayer.getHero() == Hero.LUCIO and distance(eventPlayer, eventPlayer.Chase_Target_Player) <= BOSS_LUCIO_ANCHOR_DISTANCE:
            eventPlayer.Boss_Anchored = true
            eventPlayer.stopForcingThrottle()
            return
        if distance(eventPlayer, eventPlayer.Chase_Target_Player) > bossHoldDistance(eventPlayer.getHero()):
            eventPlayer.startThrottleInDirection(directionTowards(eventPlayer, eventPlayer.Chase_Target_Player), aiThrottle(), Relativity.TO_WORLD)
        else:
            eventPlayer.stopForcingThrottle()
        return

    if eventPlayer.Chase_Target_Player == null or eventPlayer.Chase_Target_Player.isAlive() != true:
        if eventPlayer.getHero() in AI_BRAIN_RUSH_HEROES:
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), vect(Brain_Positions[0].x, eventPlayer.getEyePosition().y, Brain_Positions[0].z)), 270)
            eventPlayer.startThrottleInDirection(directionTowards(eventPlayer.getPosition(), vect(Brain_Positions[0].x, eventPlayer.getPosition().y, Brain_Positions[0].z)), AI_THROTTLE, Relativity.TO_WORLD)
        else:
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), Brain_Positions[0].getPosition()), 270)
            eventPlayer.startThrottleInDirection(directionTowards(eventPlayer, Brain_Positions[0].getPosition()), aiThrottle(), Relativity.TO_WORLD)
    else:
        eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.Chase_Target_Player.getEyePosition() - vect(0, 0.3, 0)), 270)
        eventPlayer.startThrottleInDirection(directionTowards(eventPlayer, eventPlayer.Chase_Target_Player), aiThrottle(), Relativity.TO_WORLD)


def stuckCheck():
    @Name "//AI Stuck Recovery"

    # 小 BOSS 没有向脑子推进的路径: 只在需要接近目标时检测卡住并原地起跳, 固定站位的卢西奥不检测。
    if eventPlayer.Is_Boss:
        if eventPlayer.Boss_Anchored or eventPlayer.Chase_Target_Player == null or eventPlayer.Chase_Target_Player.isAlive() != true or distance(eventPlayer, eventPlayer.Chase_Target_Player) <= bossHoldDistance(eventPlayer.getHero()):
            eventPlayer.No_Progress_Count = 0
            eventPlayer.Last_Progress_Position = eventPlayer.getPosition()
            return
        if eventPlayer.hasStatus(Status.STUNNED) or eventPlayer.hasStatus(Status.ROOTED) or eventPlayer.hasStatus(Status.FROZEN) or eventPlayer.hasStatus(Status.KNOCKED_DOWN):
            return
        if eventPlayer.isUsingAbility1() or eventPlayer.isUsingAbility2() or eventPlayer.isUsingUltimate():
            return
        if distance(eventPlayer.getPosition(), eventPlayer.Last_Progress_Position) >= 1.5:
            eventPlayer.No_Progress_Count = 0
            eventPlayer.Last_Progress_Position = eventPlayer.getPosition()
        else:
            eventPlayer.No_Progress_Count += 1
            if eventPlayer.No_Progress_Count >= 3:
                eventPlayer.No_Progress_Count = 0
                eventPlayer.Last_Progress_Position = eventPlayer.getPosition()
                eventPlayer.forceButtonPress(Button.JUMP)
        return

    if (eventPlayer.Chase_Target_Player != null and eventPlayer.Chase_Target_Player.isAlive() and distance(eventPlayer, eventPlayer.Chase_Target_Player) <= ZOMBIE_MELEE_RANGE) or distance(eventPlayer, Brain_Positions[0]) <= 2.5:
        eventPlayer.No_Progress_Count = 0
        eventPlayer.Last_Progress_Position = eventPlayer.getPosition()
        return
    if eventPlayer.hasStatus(Status.STUNNED) or eventPlayer.hasStatus(Status.ROOTED) or eventPlayer.hasStatus(Status.FROZEN) or eventPlayer.hasStatus(Status.KNOCKED_DOWN):
        return
    if eventPlayer.isUsingAbility1() or eventPlayer.isUsingAbility2() or eventPlayer.isUsingUltimate():
        return
    if distance(eventPlayer.getPosition(), eventPlayer.Last_Progress_Position) >= 1.5:
        eventPlayer.No_Progress_Count = 0
        eventPlayer.Last_Progress_Position = eventPlayer.getPosition()
    else:
        eventPlayer.No_Progress_Count += 1
        if eventPlayer.No_Progress_Count >= 3:
            eventPlayer.No_Progress_Count = 0
            eventPlayer.Last_Progress_Position = eventPlayer.getPosition()
            eventPlayer.Chase_Target_Player = null
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), Brain_Positions[0].getPosition()), 270)
            eventPlayer.forceButtonPress(Button.JUMP)


rule "//AI Move":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.isDummy()
    @Condition Is_Attack_Phase

    wait(eventPlayer.getSlot() * 0.016, Wait.ABORT_WHEN_FALSE)
    AITarget()
    AIMove()
    stuckCheck()
    wait(0.8, Wait.ABORT_WHEN_FALSE)
    wait(0.3, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()
