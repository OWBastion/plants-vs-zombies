#!mainFile "../main.opy"

rule "[ai]: Base Melee":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.isDummy()
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.Chase_Target_Player != null
    @Condition eventPlayer.Chase_Target_Player.isAlive()
    # 近战武器英雄改用主武器出手, 见 "[ai]: Zombie Weapon Attack"。
    @Condition eventPlayer.getHero() not in ZOMBIE_WEAPON_MELEE_HEROES
    # 只有"按住副武器就完全打不出攻击"的持续防御才挡住近战: 西格玛吸收/拉玛刹格挡。
    # 其余技能不再挡住近战, 引擎会自己忽略当前状态下无效的那次挥击。
    @Condition eventPlayer.getHero() not in [Hero.SIGMA, Hero.RAMATTRA] or not eventPlayer.isHoldingButton(Button.SECONDARY_FIRE)
    # 大招期间默认交给引擎判断; 源氏的普攻本身就是近战, 必须继续出手。
    @Condition not eventPlayer.isUsingUltimate() or eventPlayer.getHero() == Hero.GENJI

    wait(0.15, Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.MELEE)
    wait(0.5)
    if ruleCondition:
        loop()


# 只认 MELEE 键: 主武器/技能命中不附加, 否则温斯顿电枪这类持续跳伤害会按 tick 叠加。
# damage() 产生的伤害事件里 eventAbility 为空, 下面的 MELEE 条件本身就挡住了自我递归, 不需要额外开关。
# 附加伤害仍走僵尸→玩家的伤害修正, 随难度和人数缩放。
rule "[ai]: Zombie Melee Bonus Damage":
    @Event playerDealtDamage
    @Team 1
    @Condition victim.getTeam() == Team.2
    @Condition eventAbility == Button.MELEE
    @Condition eventDamage > 0

    damage(victim, eventPlayer, zombieMeleeBonusDamage())


rule "[ai]: Zombie Weapon Attack":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.isDummy()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in ZOMBIE_WEAPON_MELEE_HEROES

    if zombieWeaponInRange():
        eventPlayer.startForcingButton(Button.PRIMARY_FIRE)
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    wait(0.3)
    if ruleCondition:
        loop()
    else:
        eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)


rule "[ai]: Use Hero Abilities":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in [Hero.DVA, Hero.MAUGA, Hero.WINSTON, Hero.REINHARDT, Hero.HAZARD, Hero.ECHO, Hero.BASTION, Hero.SOLDIER, Hero.FREJA, Hero.REAPER, Hero.GENJI, Hero.TRACER, Hero.SOJOURN, Hero.ILLARI, Hero.BAPTISTE, Hero.JUNO, Hero.SIGMA, Hero.MOIRA, Hero.ANA]

    # 随机错开: 同一波生成的 bot 冷却同时就绪, 不错开会在同一帧一起放技能。
    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    if not eventPlayer.isUsingAbility1() and not eventPlayer.isUsingAbility2() and not eventPlayer.isUsingUltimate():
        if eventPlayer.getHero() != Hero.SIGMA and eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0:
            if eventPlayer.getHero() == Hero.SOLDIER:
                eventPlayer.startForcingButton(Button.ABILITY_1)
                waitUntil(not eventPlayer.isAlive() or not Is_Attack_Phase, 4)
                eventPlayer.stopForcingButton(Button.ABILITY_1)
            else:
                eventPlayer.forceButtonPress(Button.ABILITY_1)
        elif eventPlayer.getHero() in [Hero.ILLARI, Hero.BAPTISTE, Hero.JUNO, Hero.MAUGA] and eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0:
            eventPlayer.forceButtonPress(Button.ABILITY_2)
        elif eventPlayer.getHero() == Hero.SIGMA and eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0:
            # 只按一下放盾; 持续按住会把盾推到最大距离, 反而挡住自己。
            eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# Biotic Orb(技能2): 按 E 后进入选球状态, 再按副武器投伤害球。
# 渐隐(技能1)期间不能出手, 等它结束再投, 否则按键被吞。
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

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(0.2, Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# 护符(技能2): 按 E 直接投掷, 无主副交互; 冷却好就投, 给附近僵尸无敌+净化。
rule "[ai]: Kiriko Use Protection Suzu":
    @Event eachPlayer
    @Team 1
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


# 黑客入侵(技能2): 按 E 对目标施放, 无主副交互; 冷却好就用。
# 无有效目标时不进冷却, 规则会继续尝试, 不必额外判距离。
rule "[ai]: Sombra Use Hack":
    @Event eachPlayer
    @Team 1
    @Hero sombra
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# 温斯顿屏障: 冷却好就放。Jump Pack 走通用规则的 ABILITY_1, 这里补 ABILITY_2(屏障发射器)。
rule "[ai]: Winston Use Barrier":
    @Event eachPlayer
    @Team 1
    @Hero winston
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# 莱因哈特: 目标是挥锤打不到的时候才举盾接近, 进了锤子射程就收盾改主武器。
# 距离判断留在动作里: 收盾要靠 waitUntil 之后的 stop, 不能让它跟规则条件混在一起。
rule "[ai]: Reinhardt Use Barrier":
    @Event eachPlayer
    @Team 1
    @Hero reinhardt
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase

    if not zombieWeaponInRange():
        wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
        eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
        waitUntil(not eventPlayer.isAlive() or not Is_Attack_Phase or zombieWeaponInRange(), 4)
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

    if not zombieWeaponInRange():
        wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
        eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
        waitUntil(not eventPlayer.isAlive() or not Is_Attack_Phase or zombieWeaponInRange(), 4)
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

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


rule "[ai]: Lucio Speed Song":
    @Event eachPlayer
    @Team 1
    @Hero lucio
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase

    eventPlayer.forceButtonPress(Button.ABILITY_1)
    waitUntil(not eventPlayer.isAlive() or not Is_Attack_Phase, 999999986991104)


rule "[ai]: Lucio Amp":
    @Event eachPlayer
    @Team 1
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

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(3)
    if ruleCondition:
        loop()


rule "[ai]: Junker Queen Use Shout":
    @Event eachPlayer
    @Team 1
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


rule "[ai]: Torbjorn Use Overload":
    @Event eachPlayer
    @Team 1
    @Hero torbjorn
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0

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
    # 钻地持续 5.4 秒且冷却只有 50%, 一旦无条件触发就会全程钻地不出手, 所以保留唯一的距离判断。
    @Condition not zombieInMeleeRange()

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    wait(5.4)
    eventPlayer.forceButtonPress(Button.JUMP)
    if ruleCondition:
        loop()


# 大招: 名单内英雄充能满即释放; 按下后充能归零, 条件自然失效。
# 新增英雄需同时在 main.opy 的 team1 设置里放开终极技能。
#!define AI_ULT_HEROES [Hero.LUCIO, Hero.ZENYATTA, Hero.BRIGITTE, Hero.MERCY]

rule "[ai]: Use Ultimate":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() in AI_ULT_HEROES
    @Condition eventPlayer.getUltCharge() == 100

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ULTIMATE)
    wait(1)


# 天使的定位是持续空中施压, 每次复活和大招结束后都要立刻重新开大。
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

    wait(0.2, Wait.ABORT_WHEN_FALSE)
    eventPlayer.setUltCharge(100)


rule "[ai]: ram Use Ability 1":
    @Event eachPlayer
    @Team 1
    @Hero ramattra
    @Condition eventPlayer.isAlive()
    @Condition isGameInProgress()
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_1) == 0
    @Condition not eventPlayer.isUsingAbility1()
    @Condition Is_Attack_Phase
    # 格挡在冷却为 0 时会被规则一直续上, 贴脸时保留距离判断, 否则永远打不出普攻。
    @Condition not zombieInMeleeRange()

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
    waitUntil(not eventPlayer.isAlive() or not Is_Attack_Phase or zombieInMeleeRange(), 4)
    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    if ruleCondition:
        loop()


rule "[ai]: Pharah Use Ability 1":
    @Event eachPlayer
    @Team 1
    @Hero pharah
    @Condition eventPlayer.isAlive()
    @Condition isGameInProgress()
    @Condition not eventPlayer.isInAir()
    @Condition Is_Attack_Phase
    # 落点仍在脑子附近才停飞; 提前落地会自动重新起飞。
    @Condition distance(eventPlayer, Brain_Positions[0]) > AI_BRAIN_LAND_RADIUS

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    eventPlayer.startForcingButton(Button.JUMP)
    waitUntil(not eventPlayer.isAlive() or not Is_Attack_Phase or aiHorizontalDistanceToBrain() <= AI_BRAIN_LAND_RADIUS, 4)
    eventPlayer.stopForcingButton(Button.JUMP)
    if ruleCondition:
        loop()


# 哨戒炮(技能1): 朝面向方向投掷, 贴到地形后自动开火。设置里僵尸秩序之光只禁用了技能2(传送门)。
rule "[ai]: Symmetra Use Turret":
    @Event eachPlayer
    @Team 1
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


# 末日铁拳: 火箭拳绑在副武器(见 [ai]: Zombie Weapon Attack), 按一次触发前冲并击退。
# 击退已在设置里压到 0, 不必限制距离; 冷却就绪就冲。
rule "[ai]: Doomfist Use Rocket Punch":
    @Event eachPlayer
    @Team 1
    @Hero doomfist
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) == 0

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# 寡妇制造者: 毒雷(技能2)挂在目标身上持续伤害, 主武器已禁用, 补一个陷阱型技能。
rule "[ai]: Widowmaker Use Venom Mine":
    @Event eachPlayer
    @Team 1
    @Hero widowmaker
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0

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

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.JUMP)
    wait(0.25, Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.JUMP)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()


# 天使: 女武神期间获得飞行能力, 与气球僵尸(法老之鹰)一样按住跳跃升空。
# 大招由 Use Ultimate 充能满自动释放, 这里只在大招期间维持飞行输入。
rule "[ai]: Mercy Valkyrie Flight":
    @Event eachPlayer
    @Team 1
    @Hero mercy
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isUsingUltimate()
    # 空中飞到脑子上方, 或落地后仍在脑子附近才收升空; 提前落地会重新起飞。
    @Condition (eventPlayer.isInAir() and aiHorizontalDistanceToBrain() > AI_BRAIN_LAND_RADIUS) or (not eventPlayer.isInAir() and distance(eventPlayer, Brain_Positions[0]) > AI_BRAIN_LAND_RADIUS)

    eventPlayer.startForcingButton(Button.JUMP)
    waitUntil(not eventPlayer.isAlive() or not Is_Attack_Phase or not eventPlayer.isUsingUltimate() or (eventPlayer.isInAir() and aiHorizontalDistanceToBrain() <= AI_BRAIN_LAND_RADIUS) or (not eventPlayer.isInAir() and distance(eventPlayer, Brain_Positions[0]) <= AI_BRAIN_LAND_RADIUS), 20)
    eventPlayer.stopForcingButton(Button.JUMP)


# 炸药(技能2): 设置里僵尸艾什只禁用了普通攻击与短筒霰弹枪, 引信已压到 1%。
rule "[ai]: Ashe Use Dynamite":
    @Event eachPlayer
    @Team 1
    @Hero ashe
    @Condition eventPlayer.isDummy()
    @Condition eventPlayer.isAlive()
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getAbilityCooldown(Button.ABILITY_2) == 0

    wait(random.uniform(0, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_2)
    wait(1, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()
