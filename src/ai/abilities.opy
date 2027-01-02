#!mainFile "../main.opy"

rule "[ai]: Base Melee":
    @Event eachPlayer
    @Team 1
    @Condition not eventPlayer.Is_Boss
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.isDummy()
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.Chase_Target_Player != null
    @Condition eventPlayer.Chase_Target_Player.isAlive()
    @Condition eventPlayer.getHero() not in ZOMBIE_WEAPON_MELEE_HEROES
    # 其余技能不再挡住近战, 引擎会自己忽略当前状态下无效的那次挥击。
    @Condition eventPlayer.getHero() not in [Hero.SIGMA, Hero.RAMATTRA] or not eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
    # 大招期间默认交给引擎判断; 源氏的普攻本身就是近战, 必须继续出手。
    @Condition not eventPlayer.isUsingUltimate() or eventPlayer.getHero() == Hero.GENJI

    wait(0.15, Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.MELEE)
    wait(0.5)
    if ruleCondition:
        loop()


# damage() 产生的伤害事件里 eventAbility 为空, 下面的 MELEE 条件本身就挡住了自我递归, 不需要额外开关。
# 附加伤害仍走僵尸→玩家的伤害修正, 随难度和人数缩放。
rule "[ai]: Zombie Melee Bonus Damage":
    @Event playerDealtDamage
    @Team 1
    @Condition not eventPlayer.Is_Boss
    @Condition victim.getTeam() == Team.2
    @Condition eventAbility == Button.MELEE
    @Condition eventDamage > 0

    damage(victim, eventPlayer, ZOMBIE_MELEE_BONUS_FLAT + victim.getMaxHealth() * ZOMBIE_MELEE_BONUS_MAX_HP_PERCENT / 100)


rule "[ai]: Zombie Weapon Attack":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.isDummy()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in ZOMBIE_WEAPON_MELEE_HEROES
    @Condition not eventPlayer.Is_Boss

    if (
        eventPlayer.Chase_Target_Player != null
        and eventPlayer.Chase_Target_Player.isAlive()
        and distance(eventPlayer, eventPlayer.Chase_Target_Player) <= (8 if eventPlayer.getHero() == Hero.WINSTON else 5)
    ):
        eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    wait(0.3)
    if ruleCondition:
        loop()
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)


# 天使机器人限定冲击枪, 手枪即主武器, 进攻阶段直接持续开火。
rule "[ai]: Mercy Use Blaster":
    @Event eachPlayer
    @Team 1
    @Hero mercy
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.Is_Boss

    eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
    waitUntil(not eventPlayer.isAlive() or not Is_Attack_Phase, 999999986991104)
    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)


rule "[ai]: Use Hero Abilities":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.DVA, Hero.MAUGA, Hero.WINSTON, Hero.REINHARDT, Hero.HAZARD, Hero.ECHO, Hero.BASTION, Hero.SOLDIER, Hero.FREJA, Hero.REAPER, Hero.GENJI, Hero.TRACER, Hero.SOJOURN, Hero.ILLARI, Hero.BAPTISTE, Hero.JUNO, Hero.SIGMA, Hero.MOIRA, Hero.ANA]
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    if not eventPlayer.isUsingAbility1() and not eventPlayer.isUsingAbility2() and not eventPlayer.isUsingUltimate():
        if eventPlayer.getHero() != Hero.SIGMA and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            if eventPlayer.getHero() == Hero.SOLDIER:
                eventPlayer.startForcingButton(Button.ABILITY_1)
                waitUntil(not eventPlayer.isAlive() or not Is_Attack_Phase, 4)
                eventPlayer.stopForcingButton(Button.ABILITY_1)
            else:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
        elif eventPlayer.getHero() in [Hero.ILLARI, Hero.BAPTISTE, Hero.JUNO, Hero.MAUGA, Hero.ANA] and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_2)
        elif eventPlayer.getHero() == Hero.SIGMA and eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0:
            eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Moira Use Biotic Orb":
    @Event eachPlayer
    @Team 1
    @Hero moira
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.isUsingAbility1()
    @Condition not eventPlayer.isUsingAbility2()
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    # 按 E 进入选球状态后技能2冷却/使用中条件会变假, 等待若用 ABORT_WHEN_FALSE 会中止规则, 辅助攻击永远按不到。
    wait(0.2, Wait.IGNORE_CONDITION)
    eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Kiriko Use Protection Suzu":
    @Event eachPlayer
    @Team 1
    @Condition not eventPlayer.Is_Boss
    @Hero kiriko
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Sombra Use Hack":
    @Event eachPlayer
    @Team 1
    @Hero sombra
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Winston Use Barrier":
    @Event eachPlayer
    @Team 1
    @Hero winston
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# 莱因哈特: 目标是挥锤打不到的时候才举盾接近, 进了锤子射程就收盾改主武器。
rule "[ai]: Reinhardt Use Barrier":
    @Event eachPlayer
    @Team 1
    @Hero reinhardt
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.Is_Boss

    if (
        eventPlayer.Chase_Target_Player == null
        or not eventPlayer.Chase_Target_Player.isAlive()
        or distance(eventPlayer, eventPlayer.Chase_Target_Player) > (8 if eventPlayer.getHero() == Hero.WINSTON else 5)
    ):
        wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
        eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
        waitUntil(
            not eventPlayer.isAlive()
            or not Is_Attack_Phase
            or (
                eventPlayer.Chase_Target_Player != null
                and eventPlayer.Chase_Target_Player.isAlive()
                and distance(eventPlayer, eventPlayer.Chase_Target_Player) <= (8 if eventPlayer.getHero() == Hero.WINSTON else 5)
            ),
            4
        )
        eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Brigitte Use Barrier":
    @Event eachPlayer
    @Team 1
    @Hero brigitte
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.Is_Boss

    if (
        eventPlayer.Chase_Target_Player == null
        or not eventPlayer.Chase_Target_Player.isAlive()
        or distance(eventPlayer, eventPlayer.Chase_Target_Player) > (8 if eventPlayer.getHero() == Hero.WINSTON else 5)
    ):
        wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
        eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
        waitUntil(
            not eventPlayer.isAlive()
            or not Is_Attack_Phase
            or (
                eventPlayer.Chase_Target_Player != null
                and eventPlayer.Chase_Target_Player.isAlive()
                and distance(eventPlayer, eventPlayer.Chase_Target_Player) <= (8 if eventPlayer.getHero() == Hero.WINSTON else 5)
            ),
            4
        )
        eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# 标枪旋转(E): 旋转期间无法攻击, 但冷却够长, 不再限制距离。
rule "[ai]: Orisa Use Ability 2":
    @Event eachPlayer
    @Team 1
    @Hero orisa
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Zarya Use Barrier":
    @Event eachPlayer
    @Team 1
    @Hero zarya
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Orisa Use Fortify":
    @Event eachPlayer
    @Team 1
    @Hero orisa
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Cassidy Use Roll":
    @Event eachPlayer
    @Team 1
    @Hero cassidy
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Lucio Speed Song":
    @Event eachPlayer
    @Team 1
    @Condition not eventPlayer.Is_Boss
    @Hero lucio
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase

    eventPlayer.forceButtonPress(Button.ABILITY_1)
    waitUntil(not eventPlayer.isAlive() or not Is_Attack_Phase, 999999986991104)


rule "[ai]: Lucio Amp":
    @Event eachPlayer
    @Team 1
    @Condition not eventPlayer.Is_Boss
    @Hero lucio
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Roadhog Use Breather":
    @Event eachPlayer
    @Team 1
    @Hero roadhog
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.5
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(3)
    if ruleCondition:
        loop()


# 链钩射程 20 米, 只钩当前追击目标(已朝向目标), 避免超距或朝脑子空钩浪费冷却。
rule "[ai]: Roadhog Use Chain Hook":
    @Event eachPlayer
    @Team 1
    @Hero roadhog
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.Chase_Target_Player != null
    @Condition eventPlayer.Chase_Target_Player.isAlive()
    @Condition distance(eventPlayer, eventPlayer.Chase_Target_Player) <= 20
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0
    @Condition not eventPlayer.isUsingAbility1()
    @Condition not eventPlayer.isUsingAbility2()
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Junker Queen Use Shout":
    @Event eachPlayer
    @Team 1
    @Condition not eventPlayer.Is_Boss
    @Hero junker_queen
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Junker Queen Use Secondary Fire":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.Is_Boss
    @Hero junker_queen
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.Chase_Target_Player != null
    @Condition eventPlayer.Chase_Target_Player.isAlive()

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
    wait(2.2, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Torbjorn Use Overload":
    @Event eachPlayer
    @Team 1
    @Hero torbjorn
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: venture Use Ability 1":
    @Event eachPlayer
    @Team 1
    @Hero venture
    @Condition eventPlayer.isAlive()
    @Condition isGameInProgress()
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.Is_Boss
    @Condition (
        eventPlayer.Chase_Target_Player == null
        or not eventPlayer.Chase_Target_Player.isAlive()
        or distance(eventPlayer, eventPlayer.Chase_Target_Player) > ZOMBIE_MELEE_RANGE
    )

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    wait(5.4)
    eventPlayer.forceButtonPress(Button.JUMP)
    if ruleCondition:
        loop()


# 大招: 名单内普通僵尸充能满且全场正在放大招的僵尸少于上限时才释放; 随机等 4~5 秒错开释放, 避免同帧攒满的一批僵尸同时按 Q 炸房。
#!define AI_ULT_HEROES [Hero.LUCIO, Hero.ZENYATTA, Hero.BRIGITTE, Hero.MERCY]
#!define AI_NORMAL_ULT_MAX_ACTIVE 5

rule "[ai]: Use Ultimate":
    @Event eachPlayer
    @Team 1
    @Condition not eventPlayer.Is_Boss
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in AI_ULT_HEROES
    @Condition eventPlayer.getUltCharge() == 100
    @Condition not eventPlayer.isUsingUltimate()
    @Condition len(getLivingPlayers(Team.1).filter(lambda player: player.isUsingUltimate())) < AI_NORMAL_ULT_MAX_ACTIVE

    wait(random.uniform(4, 5), Wait.ABORT_WHEN_FALSE)
    if len(getLivingPlayers(Team.1).filter(lambda player: player.isUsingUltimate())) < AI_NORMAL_ULT_MAX_ACTIVE:
        eventPlayer.startForcingButton(Button.ULTIMATE)
        wait(0.2, Wait.IGNORE_CONDITION)
        eventPlayer.stopForcingButton(Button.ULTIMATE)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# 内建复活会清空充能, 仅靠 ultGen 攒不满; 这里在进攻阶段直接补满, 由 Use Ultimate 正常释放。
rule "[ai]: Mercy Refill Ultimate":
    @Event eachPlayer
    @Team 1
    @Hero mercy
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.isUsingUltimate()
    @Condition eventPlayer.getUltCharge() < 100
    @Condition not eventPlayer.Is_Boss

    wait(0.2, Wait.ABORT_WHEN_FALSE)
    eventPlayer.setUltCharge(100)


rule "[ai]: ram Use Ability 1":
    @Event eachPlayer
    @Team 1
    @Condition not eventPlayer.Is_Boss
    @Hero ramattra
    @Condition eventPlayer.isAlive()
    @Condition isGameInProgress()
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0
    @Condition not eventPlayer.isUsingAbility1()
    @Condition Is_Attack_Phase
    @Condition (
        eventPlayer.Chase_Target_Player == null
        or not eventPlayer.Chase_Target_Player.isAlive()
        or distance(eventPlayer, eventPlayer.Chase_Target_Player) > ZOMBIE_MELEE_RANGE
    )

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
    waitUntil(
        not eventPlayer.isAlive()
        or not Is_Attack_Phase
        or (eventPlayer.Chase_Target_Player != null and eventPlayer.Chase_Target_Player.isAlive() and distance(eventPlayer, eventPlayer.Chase_Target_Player) <= ZOMBIE_MELEE_RANGE),
        4
    )
    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    if ruleCondition:
        loop()


rule "[ai]: Pharah Use Ability 1":
    @Event eachPlayer
    @Team 1
    @Hero pharah
    @Condition eventPlayer.isAlive()
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.Is_Boss
    @Condition not eventPlayer.isInAir()
    @Condition distance(eventPlayer, Brain_Positions[0]) > AI_BRAIN_LAND_RADIUS

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    eventPlayer.startForcingButton(Button.JUMP)
    waitUntil(
        not eventPlayer.isAlive()
        or not Is_Attack_Phase
        or distance(eventPlayer.getPosition(), vect(Brain_Positions[0].x, eventPlayer.getPosition().y, Brain_Positions[0].z)) <= AI_BRAIN_LAND_RADIUS,
        4
    )
    eventPlayer.stopForcingButton(Button.JUMP)
    if ruleCondition:
        loop()


rule "[ai]: Symmetra Use Turret":
    @Event eachPlayer
    @Team 1
    @Condition not eventPlayer.Is_Boss
    @Hero symmetra
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# 击退已在设置里压到 0, 不必限制距离; 冷却就绪就按住蓄力后松开。
rule "[ai]: Doomfist Use Rocket Punch":
    @Event eachPlayer
    @Team 1
    @Hero doomfist
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.isUsingAbility2()
    @Condition eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
    wait(random.uniform(0.32, 1.6))
    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# 悍猛格挡(技能2)是持续引导, 最多 2.5 秒; 等引导结束再让冷却条件决定是否重复。
rule "[ai]: Doomfist Use Power Block":
    @Event eachPlayer
    @Team 1
    @Hero doomfist
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.isUsingAbility1()
    @Condition not eventPlayer.isUsingAbility2()
    @Condition not eventPlayer.isUsingUltimate()
    @Condition not eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(2.5, Wait.ABORT_WHEN_FALSE)


rule "[ai]: Widowmaker Use Grappling Hook":
    @Event eachPlayer
    @Team 1
    @Hero widowmaker
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.isUsingAbility1()
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Widowmaker Use Venom Mine":
    @Event eachPlayer
    @Team 1
    @Hero widowmaker
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# 半藏: 跃迁是"空中再按一次跳跃"。工坊按钮枚举没有 ABILITY_3, 靠起跳后补一次 JUMP 触发。
# 冷却由设置里的 ability3Cooldown% 控制, 规则只负责输入; 落地后重新起跳再补。
rule "[ai]: Hanzo Use Lunge":
    @Event eachPlayer
    @Team 1
    @Hero hanzo
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.JUMP)
    wait(0.25, Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.JUMP)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# 大招由 Use Ultimate 充能满自动释放, 这里只在大招期间维持飞行输入。
rule "[ai]: Mercy Valkyrie Flight":
    @Event eachPlayer
    @Team 1
    @Hero mercy
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.Is_Boss
    @Condition eventPlayer.isUsingUltimate()
    @Condition (
        (eventPlayer.isInAir() and distance(eventPlayer.getPosition(), vect(Brain_Positions[0].x, eventPlayer.getPosition().y, Brain_Positions[0].z)) > AI_BRAIN_LAND_RADIUS)
        or (not eventPlayer.isInAir() and distance(eventPlayer, Brain_Positions[0]) > AI_BRAIN_LAND_RADIUS)
    )

    eventPlayer.startForcingButton(Button.JUMP)
    waitUntil(
        not eventPlayer.isAlive()
        or not Is_Attack_Phase
        or not eventPlayer.isUsingUltimate()
        or (eventPlayer.isInAir() and distance(eventPlayer.getPosition(), vect(Brain_Positions[0].x, eventPlayer.getPosition().y, Brain_Positions[0].z)) <= AI_BRAIN_LAND_RADIUS)
        or (not eventPlayer.isInAir() and distance(eventPlayer, Brain_Positions[0]) <= AI_BRAIN_LAND_RADIUS),
        20
    )
    eventPlayer.stopForcingButton(Button.JUMP)


rule "[ai]: Ashe Use Dynamite":
    @Event eachPlayer
    @Team 1
    @Hero ashe
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
    @Condition not eventPlayer.Is_Boss

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Hudson Use Umbrella":
    @Event eachPlayer
    @Team 1
    @Hero hudson
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.Is_Boss
    @Condition eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0
    @Condition not eventPlayer.isUsingAbility1()
    @Condition not eventPlayer.isUsingAbility2()
    @Condition not eventPlayer.isUsingUltimate()

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
    waitUntil(eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) > 0, 8)


rule "[ai]: Hudson Use Abilities":
    @Event eachPlayer
    @Team 1
    @Hero hudson
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.Is_Boss
    @Condition not eventPlayer.isUsingAbility1()
    @Condition not eventPlayer.isUsingAbility2()
    @Condition not eventPlayer.isUsingUltimate()
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0 or eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
        eventPlayer.forceButtonPress(Button.ABILITY_2)
    else:
        eventPlayer.forceButtonPress(Button.ABILITY_1)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Mei Use Cryo-Freeze":
    @Event eachPlayer
    @Team 1
    @Hero mei
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.Is_Boss
    @Condition eventPlayer.getHealth() <= eventPlayer.getMaxHealth() * 0.45
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0
    @Condition not eventPlayer.isUsingAbility1()
    @Condition not eventPlayer.isUsingUltimate()

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    waitUntil(eventPlayer.getAbilityCooldown(Button.ABILITY_1) > 0, 5)


rule "[ai]: Mei Use Ice Wall":
    @Event eachPlayer
    @Team 1
    @Hero mei
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition not eventPlayer.Is_Boss
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0
    @Condition not eventPlayer.isUsingAbility1()
    @Condition not eventPlayer.isUsingAbility2()
    @Condition not eventPlayer.isUsingUltimate()

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(0.3, Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
    wait(1, Wait.ABORT_WHEN_FALSE)
