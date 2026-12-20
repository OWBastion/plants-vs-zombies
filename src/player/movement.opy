#!mainFile "../main.opy"

#!define FREE_MOVE_HEROES [Hero.TORBJORN, Hero.SHION, Hero.VENDETTA, Hero.GENJI, Hero.ANRAN, Hero.REINHARDT, Hero.BRIGITTE]

rule "[Player]: Stop move when under attack":
    @Event eachPlayer
    @Team 1
    @Condition not Debug_Enabled
    @Condition not Is_Attack_Phase

    eventPlayer.startForcingThrottle(0, 0.01, 0, 0.01, 0, 0.01)
    eventPlayer.setStatusEffect(null, Status.ROOTED, 999999986991104)
    waitUntil(Is_Attack_Phase, 999999986991104)
    eventPlayer.clearStatusEffect(Status.ROOTED)
    eventPlayer.stopForcingThrottle()


rule "[Player]: Stop move when under attack":
    @Event eachPlayer
    @Team 2
    @Condition not Debug_Enabled
    @Condition Is_Attack_Phase
    @Condition eventPlayer.getHero() not in FREE_MOVE_HEROES

    smallMessage(eventPlayer, "  无法移动，正在防御中")
    eventPlayer.startForcingThrottle(0, 0.01, 0, 0.01, 0, 0.01)
    waitUntil(not Is_Attack_Phase, 999999986991104)
    smallMessage(eventPlayer, "  准备阶段，可以移动")
    eventPlayer.clearStatusEffect(Status.ROOTED)
    eventPlayer.stopForcingThrottle()


rule "[Player]: ult reset":
    @Event eachPlayer
    @Team 2
    @Condition not Debug_Enabled
    @Condition Is_Attack_Phase
    @Condition eventPlayer.isUsingUltimate()
    @Condition eventPlayer.getHero() in [Hero.DOOMFIST, Hero.BASTION, Hero.REAPER]
    @Condition not eventPlayer.Is_Berserk

    eventPlayer.stopForcingThrottle()
    waitUntil(not eventPlayer.isUsingUltimate(), 10)
    if Debug_Enabled != true and Is_Attack_Phase and eventPlayer.getHero() in [Hero.DOOMFIST, Hero.BASTION, Hero.REAPER] and eventPlayer.Is_Berserk != true:
        eventPlayer.startForcingThrottle(0, 0.01, 0, 0.01, 0, 0.01)
