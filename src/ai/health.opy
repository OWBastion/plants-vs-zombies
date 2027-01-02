#!mainFile "../main.opy"

# 用 setMaxHealth 改上限再 setHealth 填满, 不叠额外生命池:
# 上限是真实生命, 后续真实伤害科技可以直接 setHealth 扣血, 绕过减伤修改器。
# 血量缩放 = (100 + 强度 * (人均最大生命 / 250 - 1)) + 波次成长。
# 强度 150: 玩家总血池越高, 僵尸生命增长越快, 不随难度额外提高。
#!define ZOMBIE_HEALTH_REFERENCE_PER_PLAYER 250
#!define ZOMBIE_HEALTH_SCALE_STRENGTH 150
#!define ZOMBIE_HEALTH_MIN_PERCENT 100

rule "Zombie - Compute health scale":
    @Condition isGameInProgress()
    @Condition not Is_Attack_Phase
    @Condition not isAssemblingHeroes()
    @Condition Wave_Prep_Time_Left <= Wave_Prep_Duration - 1
    @Condition getNumberOfPlayers(Team.2) > 0
    @Condition Zombie_Health_Wave != Current_Wave

    Zombie_Health_Wave = Current_Wave
    Player_List = getPlayers(Team.2)
    Zombie_Health_Percent = 0
    for Loop_Index in range(len(Player_List)):
        Zombie_Health_Percent += Player_List[Loop_Index].getMaxHealth()
    Zombie_Health_Percent = 100 + ZOMBIE_HEALTH_SCALE_STRENGTH * (Zombie_Health_Percent / (ZOMBIE_HEALTH_REFERENCE_PER_PLAYER * getNumberOfPlayers(Team.2)) - 1)
    # 用 if 而不是 max(自身, 100): 后者会被编译成"修改全局变量(较大)", 游戏无法导入该动作。
    if Zombie_Health_Percent < ZOMBIE_HEALTH_MIN_PERCENT:
        Zombie_Health_Percent = ZOMBIE_HEALTH_MIN_PERCENT
    # 本规则只在备战阶段触发, 波次成长下标就是 Current_Wave。
    Zombie_Health_Percent += 8 * Current_Wave + 0.7 * Current_Wave * Current_Wave
    if Debug_Enabled:
        logToInspector("[生命] 第 {0} 波 僵尸生命 {1}%".format(Current_Wave + 1, Zombie_Health_Percent))


rule "Zombie - Apply health scale":
    @Event eachPlayer
    @Team 1
    @Condition isGameInProgress()
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.getHero() != null
    @Condition eventPlayer.getMaxHealth() > 0
    # 小 BOSS 生命由 ai/boss.opy 单独设置。
    @Condition not eventPlayer.Is_Boss
    @Condition Zombie_Health_Percent >= ZOMBIE_HEALTH_MIN_PERCENT
    @Condition eventPlayer.Zombie_Health_Applied_Hero != eventPlayer.getHero() or eventPlayer.Zombie_Health_Applied_Percent != Zombie_Health_Percent or eventPlayer.Zombie_Health_Applied_Wave != Zombie_Health_Wave

    # setMaxHealth 的百分比叠在大厅 health% 之后的最大生命上, 正好就是要缩放的基数。
    eventPlayer.setMaxHealth(Zombie_Health_Percent)
    # setMaxHealth 下一帧才生效; 填满时读游戏内的实际最大生命, 不用公式反推的点数。
    wait(0.016)
    eventPlayer.setHealth(eventPlayer.getMaxHealth())
    eventPlayer.Zombie_Health_Applied_Hero = eventPlayer.getHero()
    eventPlayer.Zombie_Health_Applied_Percent = Zombie_Health_Percent
    eventPlayer.Zombie_Health_Applied_Wave = Zombie_Health_Wave


rule "Zombie - Refill scale on respawn":
    @Event playerDied
    @Team 1

    eventPlayer.Zombie_Health_Applied_Percent = 0
