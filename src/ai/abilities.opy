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
    # 不再判断与目标的距离: 存活且有目标就持续挥击, 由引擎决定这一下是否命中。

    wait(0.15, Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.MELEE)
    wait(0.5)
    if ruleCondition:
        loop()


# settings 里的伤害已统一回 100%, 近战杀伤由脚本补足: 每次通用近战命中追加 固定点数 + 目标最大生命百分比。
# 只认 MELEE 键: 主武器/技能命中不附加, 否则温斯顿电枪这类持续跳伤害会按 tick 叠加。
# 附加伤害仍走僵尸→玩家的伤害修正, 随难度和人数缩放。
rule "[ai]: Zombie Melee Bonus Damage":
    @Event playerDealtDamage
    @Team 1
    @Condition victim.getTeam() == Team.2
    @Condition eventAbility == Button.MELEE
    @Condition eventDamage > 0
    # damage() 产生的派生伤害同样会以本玩家为本事件再抛一次 playerDealtDamage,
    # 没有这道开关就是同帧自我递归(见 tech/execute.opy)。
    @Condition not eventPlayer.Is_Zombie_Derived_Damage

    eventPlayer.Is_Zombie_Derived_Damage = true
    damage(victim, eventPlayer, zombieMeleeBonusDamage())
    wait(0.032)
    eventPlayer.Is_Zombie_Derived_Damage = false


# 近战武器英雄的主武器: 进入开火距离就按住, 离开就松开。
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
    @Condition eventPlayer.getHero() in [Hero.DVA, Hero.MAUGA, Hero.WINSTON, Hero.REINHARDT, Hero.HAZARD, Hero.ECHO, Hero.BASTION, Hero.SOLDIER, Hero.FREJA, Hero.REAPER, Hero.GENJI, Hero.TRACER, Hero.SOJOURN, Hero.ILLARI, Hero.BAPTISTE, Hero.JUNO, Hero.SIGMA, Hero.MOIRA]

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
            eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
            # 走到近战距离就收手, 否则会一直挡着自己的攻击。
            waitUntil(not eventPlayer.isAlive() or not Is_Attack_Phase or zombieInMeleeRange(), 4)
            eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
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


# 布里吉塔: 同样远近分主副武器。屏障不减速, 远距离举盾接近, 进连枷射程收盾。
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


# 标枪旋转(E): 装备设置里僵尸奥丽莎原本禁用了技能2。旋转期间无法攻击, 但冷却够长, 不再限制距离。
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
#!define AI_ULT_HEROES [Hero.LUCIO, Hero.ZENYATTA, Hero.BRIGITTE]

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

    wait(random.uniform(0.1, 0.6), Wait.ABORT_WHEN_FALSE)
    eventPlayer.forceButtonPress(Button.ABILITY_1)
    eventPlayer.startForcingButton(Button.JUMP)
    wait(4)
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
