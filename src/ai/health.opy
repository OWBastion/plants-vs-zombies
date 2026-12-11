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
    if Debug_Enabled:
        logToInspector("[生命] 第 {0} 波 僵尸生命 {1}%".format(Current_Wave + 1, Zombie_Health_Percent))


# 记录缩放基数: 第一波才有这个问题 —— 机器人槽位是刚建的, 出生当帧与大厅 health% 生效之间有时差,
# 读到的是英雄原始生命甚至 0, 按它缩放就把僵尸缩成原始血量, 一碰就碎。
# 第二波起槽位里已有英雄, 读到的就是稳定值。这里统一等 0.5 秒再读, 两波行为一致。
rule "Zombie - Record base max health":
    @Event eachPlayer
    @Team 1
    @Condition isGameInProgress()
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.getMaxHealth() > 0
    @Condition eventPlayer.Zombie_Health_Applied_Hero != eventPlayer.getHero()

    wait(0.5, Wait.ABORT_WHEN_FALSE)
    # 记下大厅 health% 后的实际上限, 缩放按它算。
    eventPlayer.Zombie_Health_Base_Max = eventPlayer.getMaxHealth()
    # setMaxHealth 的百分比相对英雄原始最大生命, 工坊读不到 health% 倍率:
    # 先放一次 100% 读回点数, 与基础最大生命的比值就是该英雄的 health 倍率。
    eventPlayer.setMaxHealth(100)
    wait(0.016, Wait.ABORT_WHEN_FALSE)
    eventPlayer.Zombie_Health_Ref_Max = eventPlayer.getMaxHealth()
    eventPlayer.Zombie_Health_Applied_Hero = eventPlayer.getHero()
    # 探针刚落过 100%, 清掉已应用标记让下面按真实倍数重放, 否则会停在原始生命。
    eventPlayer.Zombie_Health_Applied_Percent = 0
    if Debug_Enabled:
        logToInspector("[生命] 僵尸 {0} 基础 {1} 原始 {2} 缩放 {3}%".format(eventPlayer.getHero(), eventPlayer.Zombie_Health_Base_Max, eventPlayer.Zombie_Health_Ref_Max, Zombie_Health_Percent))


rule "Zombie - Apply health scale":
    @Event eachPlayer
    @Team 1
    @Condition isGameInProgress()
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.Zombie_Health_Applied_Hero == eventPlayer.getHero()
    @Condition eventPlayer.Zombie_Health_Ref_Max > 0
    @Condition eventPlayer.Zombie_Health_Applied_Percent != Zombie_Health_Percent or eventPlayer.Zombie_Health_Applied_Wave != Zombie_Health_Wave

    # 绝对百分比, 重复应用不会自我放大; 重生或换波次都按基础最大生命重算。
    eventPlayer.setMaxHealth(eventPlayer.Zombie_Health_Base_Max * Zombie_Health_Percent / eventPlayer.Zombie_Health_Ref_Max)
    # setMaxHealth 下一帧才生效; 填满时读游戏内的实际最大生命, 不用公式反推的点数。
    wait(0.016)
    eventPlayer.setHealth(eventPlayer.getMaxHealth())
    eventPlayer.Zombie_Health_Applied_Percent = Zombie_Health_Percent
    eventPlayer.Zombie_Health_Applied_Wave = Zombie_Health_Wave


rule "Zombie - Refill scale on respawn":
    @Event playerDied
    @Team 1

    # 上限跨死亡保留, 当前生命从出生值开始; 复位已应用标记, 重生后由应用规则重设上限并填满。
    eventPlayer.Zombie_Health_Applied_Percent = 0
