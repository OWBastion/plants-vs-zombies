#!mainFile "../main.opy"

# 僵尸生命缩放: 按队伍2玩家的实际最大生命给僵尸抬高生命上限。
# 目的: 玩家在自定义设置里抬高自己队伍的生命, 或靠科技把生命堆高时, 僵尸同步变强, 后续波次仍有压力。
# 用 setMaxHealth 改上限再 setHealth 填满, 不叠额外生命池:
# 上限是真实生命, 后续真实伤害科技可以直接 setHealth 扣血, 绕过减伤修改器。
# 难度修正(僵尸减伤)独立生效。
#!define ZOMBIE_HEALTH_REFERENCE_PER_PLAYER 250
#!define ZOMBIE_HEALTH_SCALE_STRENGTH 75
#!define ZOMBIE_HEALTH_MIN_PERCENT 100

# 每波备战阶段算一次并冻结, 进攻中玩家的临时生命变化不会反复重设上限。
# 口径: 队伍2所有玩家最大生命相加, 除以 基准×人数 还原成人均后再转成僵尸生命倍数;
# 这样人数不会被重复放大, 人数压力仍由难度修正处理。
# 不设上限: 玩家自己改设置抬血量, 就由玩家承担僵尸同步变硬的结果。
rule "Zombie - Compute health scale":
    @Condition isGameInProgress()
    @Condition not Is_Attack_Phase
    @Condition not isAssemblingHeroes()
    # 等 1 秒: 波次结束后狂战士之魂等临时生命还在恢复中, 读到 21 倍生命会把整波倍数抬高。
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
    # 无尽模式超过最大攻击波次后, 在总血池换算之上再叠加按溢出波数二次增长的加成。
    Zombie_Health_Percent += endlessZombieHealthBonusPercent()
    if Debug_Enabled:
        logToInspector("[生命] 第 {0} 波 僵尸生命 {1}%".format(Current_Wave + 1, Zombie_Health_Percent))


rule "Zombie - Apply health scale":
    @Event eachPlayer
    @Team 1
    @Condition isGameInProgress()
    @Condition eventPlayer.isAlive()
    # 英雄就位前写的是空槽位的百分比, 出生时会按英雄重算, 第一波就是死在这里。
    @Condition eventPlayer.getHero() != null
    @Condition eventPlayer.getMaxHealth() > 0
    # 百分比没算出来前不许动上限: 0 会被当成 0%, 僵尸只剩 1 点血。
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

    # 上限跨死亡保留, 当前生命从出生值开始; 复位已应用标记, 重生后由应用规则重设上限并填满。
    eventPlayer.Zombie_Health_Applied_Percent = 0
