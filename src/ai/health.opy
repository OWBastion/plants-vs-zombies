#!mainFile "../main.opy"

# 僵尸生命缩放: 按队伍2玩家的实际最大生命给僵尸叠额外生命。
# 目的: 玩家在自定义设置里抬高自己队伍的生命, 或靠科技把生命堆高时, 僵尸同步变强, 后续波次仍有压力。
# 额外生命用不可恢复生命池叠加, 不改最大生命百分比:
# 不覆盖队伍1 的 settings health%, 重复应用也不会自我放大。
# 难度修正(僵尸减伤)独立生效, 两者相乘叠加。
#!define ZOMBIE_HEALTH_REFERENCE_PER_PLAYER 250
#!define ZOMBIE_HEALTH_SCALE_STRENGTH 75
#!define ZOMBIE_HEALTH_MIN_PERCENT 100

# 每波备战阶段算一次并冻结, 进攻中玩家的临时生命变化不会反复重建生命池。
# 口径: 队伍2所有玩家最大生命相加, 除以 基准×人数 还原成人均后再转成僵尸额外生命;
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


rule "Zombie - Apply health scale":
    @Event eachPlayer
    @Team 1
    @Condition isGameInProgress()
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.Zombie_Health_Applied_Percent != Zombie_Health_Percent or eventPlayer.Zombie_Health_Applied_Wave != Zombie_Health_Wave or (Zombie_Health_Percent > 100 and eventPlayer.Zombie_Health_Pool == null)

    # 复活、换波次或槽位被新机器人复用时旧池已失效, 重建前只清引用; 仍存活时换倍率才真正移除。
    if eventPlayer.Zombie_Health_Pool != null:
        removeHealthPool(eventPlayer.Zombie_Health_Pool)
        eventPlayer.Zombie_Health_Pool = null
    if Zombie_Health_Percent > 100:
        eventPlayer.addHealthPool(Health.NORMAL, ceil(eventPlayer.getMaxHealth() * (Zombie_Health_Percent - 100) / 100), false, false)
        eventPlayer.Zombie_Health_Pool = getLastCreatedHealthPool()
    eventPlayer.Zombie_Health_Applied_Percent = Zombie_Health_Percent
    eventPlayer.Zombie_Health_Applied_Wave = Zombie_Health_Wave


rule "Zombie - Clear health scale on death":
    @Event playerDied
    @Team 1
    @Condition eventPlayer.Zombie_Health_Pool != null

    # 生命池随死亡消失, 只清引用; 复活后由应用规则按当前波次重建。
    eventPlayer.Zombie_Health_Pool = null
